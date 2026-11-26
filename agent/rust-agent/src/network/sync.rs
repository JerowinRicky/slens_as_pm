use serde_json::Value;
use std::time::Duration;
use std::collections::HashMap;

use crate::cache::sqlite_cache::SqliteCache;
use crate::network::client::ApiClient;

pub async fn start_sync_worker(api_client: ApiClient, cache: SqliteCache, interval_seconds: u64) {
    let mut interval = tokio::time::interval(Duration::from_secs(interval_seconds));

    loop {
        interval.tick().await;

        if !api_client.has_token() {
            // Wait for enrollment/authentication
            continue;
        }

        // Try syncing pending logs
        match cache.get_pending_logs(100) {
            Ok(logs) => {
                if logs.is_empty() {
                    continue;
                }

                // Group logs by type to batch upload
                let mut grouped_logs: HashMap<String, Vec<Value>> = HashMap::new();
                let mut log_ids = Vec::new();

                for log in logs {
                    if let Ok(json_val) = serde_json::from_str::<Value>(&log.payload) {
                        grouped_logs.entry(log.log_type).or_insert_with(Vec::new).push(json_val);
                        log_ids.push(log.id);
                    }
                }

                // Sync each group
                let mut all_success = true;
                for (log_type, batch) in grouped_logs {
                    if let Err(e) = api_client.upload_logs(&log_type, batch).await {
                        eprintln!("Failed to upload batch logs of type {}: {}", log_type, e);
                        all_success = false;
                        break; // Stop sync flow this interval
                    }
                }

                // If uploads completed, purge log cache registry
                if all_success {
                    if let Err(e) = cache.delete_logs(&log_ids) {
                        eprintln!("Failed to purge logs from SQLite local cache: {}", e);
                    } else {
                        println!("Successfully synced {} cached logs to the server", log_ids.len());
                    }
                }
            }
            Err(e) => {
                eprintln!("Error querying SQLite offline cache: {}", e);
            }
        }
    }
}
