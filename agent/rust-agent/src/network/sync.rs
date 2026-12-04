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

                // Group logs by type to isolate batch uploads and cache cleanup per log_type
                let mut grouped_logs: HashMap<String, Vec<(i64, Value)>> = HashMap::new();

                for log in logs {
                    if let Ok(json_val) = serde_json::from_str::<Value>(&log.payload) {
                        grouped_logs
                            .entry(log.log_type)
                            .or_insert_with(Vec::new)
                            .push((log.id, json_val));
                    }
                }

                // Sync each group independently so one failing type never blocks other log types
                for (log_type, items) in grouped_logs {
                    let (type_ids, batch): (Vec<i64>, Vec<Value>) = items.into_iter().unzip();
                    match api_client.upload_logs(&log_type, batch).await {
                        Ok(_) => {
                            if let Err(e) = cache.delete_logs(&type_ids) {
                                eprintln!("Failed to purge {} logs from SQLite local cache: {}", log_type, e);
                            } else {
                                println!("Successfully synced {} {} logs to the server", type_ids.len(), log_type);
                            }
                        }
                        Err(e) => {
                            eprintln!("Failed to upload batch logs of type {}: {}", log_type, e);
                        }
                    }
                }
            }
            Err(e) => {
                eprintln!("Error querying SQLite offline cache: {}", e);
            }
        }
    }
}
