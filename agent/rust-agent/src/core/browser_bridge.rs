use std::net::SocketAddr;
use tokio::net::{TcpListener, TcpStream};
use tokio_tungstenite::accept_async;
use futures_util::StreamExt;
use serde_json::Value;
use log::{info, error};

use crate::cache::sqlite_cache::SqliteCache;

pub async fn start_browser_ws_bridge(port: u16, cache: SqliteCache) {
    let addr = SocketAddr::from(([127, 0, 0, 1], port));
    let listener = match TcpListener::bind(&addr).await {
        Ok(l) => l,
        Err(e) => {
            error!("Failed to bind WebSocket bridge to port {}: {}", port, e);
            return;
        }
    };
    info!("Browser WebSocket bridge listening on ws://{}", addr);

    while let Ok((stream, _)) = listener.accept().await {
        let cache_clone = cache.clone();
        tokio::spawn(async move {
            if let Err(e) = handle_connection(stream, cache_clone).await {
                error!("Browser WS bridge connection error: {}", e);
            }
        });
    }
}

async fn handle_connection(stream: TcpStream, cache: SqliteCache) -> Result<(), Box<dyn std::error::Error>> {
    let ws_stream = accept_async(stream).await?;
    let (_, mut read) = ws_stream.split();

    while let Some(msg) = read.next().await {
        let msg = msg?;
        if msg.is_text() {
            let text = msg.to_text()?;
            if let Ok(mut json_val) = serde_json::from_str::<Value>(text) {
                let active_user = if cfg!(target_os = "windows") {
                    std::env::var("USERNAME").unwrap_or_else(|_| "UnknownUser".to_string())
                } else {
                    std::env::var("USER").unwrap_or_else(|_| "UnknownUser".to_string())
                };

                if let Some(obj) = json_val.as_object_mut() {
                    obj.insert("user_identity".to_string(), Value::String(active_user));
                }

                let serialized = serde_json::to_string(&json_val)?;
                if let Err(e) = cache.save_log("browser", &serialized) {
                    error!("Failed to cache browser log: {}", e);
                }
            }
        }
    }
    Ok(())
}
