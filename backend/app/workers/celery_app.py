import redis.utils
import redis.connection
redis.utils.DEFAULT_RESP_VERSION = 2
redis.connection.DEFAULT_RESP_VERSION = 2

from celery import Celery
from app.core.config import settings

celery_app = Celery(
    "emp_workers",
    broker=settings.REDIS_URL,
    backend=settings.REDIS_URL,
    include=["app.workers.tasks"]
)

celery_app.conf.update(
    task_serializer="json",
    accept_content=["json"],
    result_serializer="json",
    timezone="UTC",
    enable_utc=True,
    task_track_started=True,
    task_acks_late=True,
    worker_prefetch_multiplier=1,
    redis_protocol_version=2,
    broker_transport_options={"protocol_version": 2},
    beat_schedule={
        "check-offline-devices": {
            "task": "app.workers.tasks.check_offline_devices",
            "schedule": 60.0,  # Every 60 seconds
        },
        "daily-productivity-roll-up": {
            "task": "app.workers.tasks.daily_productivity_rollup",
            "schedule": 3600.0,  # Every hour
        },
        "process-audit-stream": {
            "task": "app.workers.tasks.process_audit_stream",
            "schedule": 10.0,  # Every 10 seconds
        },
    },
)
