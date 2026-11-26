use rusqlite::{params, Connection, Result};
use std::path::Path;
use std::sync::{Arc, Mutex};

#[derive(Clone)]
pub struct SqliteCache {
    conn: Arc<Mutex<Connection>>,
}

pub struct PendingLog {
    pub id: i64,
    pub log_type: String,
    pub payload: String,
}

impl SqliteCache {
    pub fn new<P: AsRef<Path>>(db_path: P) -> Result<Self> {
        let conn = Connection::open(db_path)?;
        conn.busy_timeout(std::time::Duration::from_secs(5))?;
        
        // Initialize cache table
        conn.execute(
            "CREATE TABLE IF NOT EXISTS offline_logs (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                log_type TEXT NOT NULL,
                payload TEXT NOT NULL,
                created_at DATETIME DEFAULT CURRENT_TIMESTAMP
            )",
            [],
        )?;

        Ok(Self {
            conn: Arc::new(Mutex::new(conn)),
        })
    }

    pub fn save_log(&self, log_type: &str, payload_json: &str) -> Result<()> {
        let lock = self.conn.lock().unwrap();
        lock.execute(
            "INSERT INTO offline_logs (log_type, payload) VALUES (?1, ?2)",
            params![log_type, payload_json],
        )?;
        Ok(())
    }

    pub fn get_pending_logs(&self, limit: usize) -> Result<Vec<PendingLog>> {
        let lock = self.conn.lock().unwrap();
        let mut stmt = lock.prepare(
            "SELECT id, log_type, payload FROM offline_logs ORDER BY id ASC LIMIT ?1"
        )?;
        
        let log_iter = stmt.query_map([limit], |row| {
            Ok(PendingLog {
                id: row.get(0)?,
                log_type: row.get(1)?,
                payload: row.get(2)?,
            })
        })?;

        let mut logs = Vec::new();
        for log in log_iter {
            logs.push(log?);
        }
        Ok(logs)
    }

    pub fn delete_logs(&self, ids: &[i64]) -> Result<()> {
        if ids.is_empty() {
            return Ok(());
        }
        let mut lock = self.conn.lock().unwrap();
        let tx = lock.transaction()?;
        {
            let mut stmt = tx.prepare("DELETE FROM offline_logs WHERE id = ?1")?;
            for id in ids {
                stmt.execute(params![id])?;
            }
        }
        tx.commit()?;
        Ok(())
    }
}
