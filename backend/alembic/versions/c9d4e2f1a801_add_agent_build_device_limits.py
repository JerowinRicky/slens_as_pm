"""add_agent_build_device_limits

Revision ID: c9d4e2f1a801
Revises: 83ef0af41132
Create Date: 2026-12-01 17:16:00.000000

"""
from typing import Sequence, Union

from alembic import op
import sqlalchemy as sa


# revision identifiers, used by Alembic.
revision: str = 'c9d4e2f1a801'
down_revision: Union[str, None] = '83ef0af41132'
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None


def upgrade() -> None:
    op.create_table(
        'agent_builds',
        sa.Column('id', sa.Uuid(), nullable=False),
        sa.Column('organization_id', sa.Uuid(), nullable=False),
        sa.Column('max_devices', sa.Integer(), nullable=True),
        sa.Column('created_by', sa.Uuid(), nullable=True),
        sa.Column('created_at', sa.DateTime(timezone=True), server_default=sa.text('now()'), nullable=False),
        sa.ForeignKeyConstraint(['created_by'], ['users.id'], ondelete='SET NULL'),
        sa.ForeignKeyConstraint(['organization_id'], ['organizations.id'], ondelete='CASCADE'),
        sa.PrimaryKeyConstraint('id')
    )
    op.create_index(op.f('ix_agent_builds_organization_id'), 'agent_builds', ['organization_id'], unique=False)
    op.add_column('agent_configs', sa.Column('max_devices', sa.Integer(), nullable=True))
    op.add_column('devices', sa.Column('build_id', sa.Uuid(), nullable=True))
    op.create_index(op.f('ix_devices_build_id'), 'devices', ['build_id'], unique=False)
    op.create_foreign_key(None, 'devices', 'agent_builds', ['build_id'], ['id'], ondelete='SET NULL')


def downgrade() -> None:
    op.drop_constraint(None, 'devices', type_='foreignkey')
    op.drop_index(op.f('ix_devices_build_id'), table_name='devices')
    op.drop_column('devices', 'build_id')
    op.drop_column('agent_configs', 'max_devices')
    op.drop_index(op.f('ix_agent_builds_organization_id'), table_name='agent_builds')
    op.drop_table('agent_builds')
