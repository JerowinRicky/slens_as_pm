"""
create_superuser.py
-------------------
Bootstrap the very first SuperAdmin user in the database.
Run from the backend directory:

    python create_superuser.py

Edit the USER / ORG variables below, or pass them as env vars:
    EMAIL=admin@example.com PASSWORD=secret python create_superuser.py
"""

import asyncio
import os
import uuid
from sqlalchemy.ext.asyncio import create_async_engine, AsyncSession
from sqlalchemy.orm import sessionmaker
from sqlalchemy import select

# ── Load DATABASE_URL from .env if python-dotenv is available ──
try:
    from dotenv import load_dotenv
    load_dotenv(os.path.join(os.path.dirname(__file__), ".env"))
except ImportError:
    pass

DATABASE_URL = os.getenv(
    "DATABASE_URL",
    "postgresql+asyncpg://postgres:PG%40123@localhost:5432/ems_seize",
)

# ── Superuser details (override via env vars or edit here) ──
ORG_NAME    = os.getenv("ORG_NAME",    "Seize Technologies")
FIRST_NAME  = os.getenv("FIRST_NAME",  "Super")
LAST_NAME   = os.getenv("LAST_NAME",   "Admin")
EMAIL       = os.getenv("EMAIL",       "superadmin@seize.local")
PASSWORD    = os.getenv("PASSWORD",    "Admin@1234!")


async def main():
    from app.auth.jwt import hash_password
    from app.models.user import Organization, User

    engine = create_async_engine(DATABASE_URL, echo=False)
    async_session = sessionmaker(engine, class_=AsyncSession, expire_on_commit=False)

    async with async_session() as db:
        # ── 1. Find or create organization ──
        result = await db.execute(select(Organization).where(Organization.name == ORG_NAME))
        org = result.scalar_one_or_none()
        if org is None:
            org = Organization(id=uuid.uuid4(), name=ORG_NAME)
            db.add(org)
            await db.flush()
            print(f"[+] Created organization: '{ORG_NAME}' ({org.id})")
        else:
            print(f"[~] Using existing organization: '{org.name}' ({org.id})")

        # ── 2. Check if a user with this email already exists ──
        result = await db.execute(select(User).where(User.email == EMAIL))
        existing = result.scalar_one_or_none()
        if existing:
            print(f"[!] User '{EMAIL}' already exists (role={existing.role}). Aborting.")
            return

        # ── 3. Create the SuperAdmin user ──
        user = User(
            id=uuid.uuid4(),
            organization_id=org.id,
            email=EMAIL,
            password_hash=hash_password(PASSWORD),
            first_name=FIRST_NAME,
            last_name=LAST_NAME,
            role="SuperAdmin",
            is_active=True,
        )
        db.add(user)
        await db.commit()

        print()
        print("=" * 50)
        print("  SuperAdmin created successfully!")
        print(f"  Email   : {EMAIL}")
        print(f"  Password: {PASSWORD}")
        print(f"  Org     : {ORG_NAME}")
        print(f"  User ID : {user.id}")
        print("=" * 50)
        print()
        print("  Change the password after first login!")


if __name__ == "__main__":
    asyncio.run(main())
