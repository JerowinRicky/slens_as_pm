from datetime import datetime
from typing import Annotated
from uuid import UUID, uuid4
from sqlalchemy.orm import DeclarativeBase, mapped_column, Mapped
from sqlalchemy import DateTime, func

class Base(DeclarativeBase):
    pass

# Common type annotations for fields to prevent duplication
int_pk = Annotated[int, mapped_column(primary_key=True, autoincrement=True)]
uuid_pk = Annotated[UUID, mapped_column(primary_key=True, default=uuid4)]
created_at_dt = Annotated[datetime, mapped_column(DateTime(timezone=True), server_default=func.now())]
updated_at_dt = Annotated[datetime, mapped_column(DateTime(timezone=True), server_default=func.now(), onupdate=func.now())]
