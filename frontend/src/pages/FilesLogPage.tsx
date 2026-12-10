import { useCallback, useEffect, useState } from 'react';
import {
  Box, Typography, Card, CardContent, Grid, Chip, TextField,
  FormControl, InputLabel, Select, MenuItem, Table, TableBody,
  TableCell, TableContainer, TableHead, TableRow, Button,
  InputAdornment, Pagination, Tooltip,
} from '@mui/material';
import {
  FolderCopy, Search, Refresh, ContentCopy, ContentCut,
  NoteAdd, DeleteOutlined, DriveFileRenameOutline, InsertDriveFile, Folder, EditNote,
} from '@mui/icons-material';
import {
  getFileLogs, getTeams, getDevices,
  type FileActivityLogItem, type FileActivitySummary, type Team, type Device,
} from '../services/empApi';
import { StatCardSkeleton, TableRowsSkeleton } from '../components/Skeletons';

const ACTION_STYLE: Record<string, { label: string; color: string; bg: string }> = {
  COPY:   { label: 'Copied',  color: '#2563EB', bg: 'rgba(37, 99, 235, 0.12)' },
  CUT:    { label: 'Cut',     color: '#D97706', bg: 'rgba(245, 158, 11, 0.14)' },
  CREATE: { label: 'Created', color: '#059669', bg: 'rgba(16, 185, 129, 0.12)' },
  DELETE: { label: 'Deleted', color: '#DC2626', bg: 'rgba(239, 68, 68, 0.12)' },
  RENAME: { label: 'Renamed', color: '#7C3AED', bg: 'rgba(124, 58, 237, 0.12)' },
  MODIFY: { label: 'Edited',  color: '#0284C7', bg: 'rgba(2, 132, 199, 0.12)' },
};

const fmtFileSize = (bytes?: number | null, isDir?: boolean) => {
  if (isDir) return 'Folder';
  if (bytes == null) return '—';
  if (bytes < 1024) return `${bytes} B`;
  if (bytes < 1024 * 1024) return `${(bytes / 1024).toFixed(1)} KB`;
  if (bytes < 1024 * 1024 * 1024) return `${(bytes / (1024 * 1024)).toFixed(2)} MB`;
  return `${(bytes / (1024 * 1024 * 1024)).toFixed(2)} GB`;
};

const PAGE_SIZE = 50;

export default function FilesLogPage() {
  const [items, setItems] = useState<FileActivityLogItem[]>([]);
  const [summary, setSummary] = useState<FileActivitySummary>({
    total: 0, copied: 0, cut: 0, created: 0, deleted: 0, renamed: 0, modified: 0,
  });
  const [total, setTotal] = useState(0);
  const [page, setPage] = useState(1);
  const [pageSize, setPageSize] = useState(PAGE_SIZE);

  const [teams, setTeams] = useState<Team[]>([]);
  const [devices, setDevices] = useState<Device[]>([]);

  const [selectedTeam, setSelectedTeam] = useState<string>('all');
  const [selectedDevice, setSelectedDevice] = useState<string>('all');
  const [selectedAction, setSelectedAction] = useState<string>('ALL');
  const [search, setSearch] = useState<string>('');
  const [startDate, setStartDate] = useState<string>('');
  const [endDate, setEndDate] = useState<string>('');

  const [initialLoading, setInitialLoading] = useState(true);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    Promise.all([getTeams(), getDevices()])
      .then(([teamRes, devRes]) => {
        setTeams(Array.isArray(teamRes.data) ? teamRes.data : []);
        setDevices(Array.isArray(devRes.data) ? devRes.data : []);
      })
      .catch(() => {});
  }, []);

  const fetchLogs = useCallback(async () => {
    setLoading(true);
    try {
      const res = await getFileLogs({
        team_id: selectedTeam !== 'all' ? selectedTeam : undefined,
        device_id: selectedDevice !== 'all' ? selectedDevice : undefined,
        action: selectedAction !== 'ALL' ? selectedAction : undefined,
        search: search.trim() || undefined,
        start_date: startDate || undefined,
        end_date: endDate || undefined,
        page,
        page_size: pageSize,
      });
      setItems(res.data.items || []);
      setSummary(res.data.summary || { total: 0, copied: 0, cut: 0, created: 0, deleted: 0, renamed: 0, modified: 0 });
      setTotal(res.data.total || 0);
    } catch (err) {
      console.error('Failed to fetch file logs:', err);
      setItems([]);
    } finally {
      setLoading(false);
      setInitialLoading(false);
    }
  }, [selectedTeam, selectedDevice, selectedAction, search, startDate, endDate, page, pageSize]);

  useEffect(() => {
    fetchLogs();
  }, [fetchLogs]);

  const filteredEndpoints = devices.filter((d) => {
    if (selectedTeam === 'all') return true;
    if (selectedTeam === 'unassigned') return !d.team_id;
    return d.team_id === selectedTeam;
  });

  const handleTeamChange = (val: string) => {
    setSelectedTeam(val);
    setSelectedDevice('all');
    setPage(1);
  };

  const totalPages = Math.max(1, Math.ceil(total / pageSize));

  return (
    <Box sx={{ p: 0.5 }}>
      {/* Header */}
      <Box sx={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', mb: 2, flexWrap: 'wrap', gap: 1.5 }}>
        <Box sx={{ display: 'flex', alignItems: 'center', gap: 1 }}>
          <FolderCopy sx={{ color: '#2563EB' }} />
          <Box>
            <Typography variant="h6" sx={{ fontWeight: 700, color: '#0F172A', lineHeight: 1.2 }}>
              Files Activity Log
            </Typography>
          </Box>
        </Box>

        <Button
          size="small"
          variant="outlined"
          startIcon={<Refresh fontSize="small" />}
          onClick={fetchLogs}
          disabled={loading}
        >
          Refresh
        </Button>
      </Box>

      {/* Summary KPI Row */}
      <Grid container spacing={1.5} sx={{ mb: 2 }}>
        {initialLoading ? (
          Array.from({ length: 6 }).map((_, i) => (
            <Grid size={{ xs: 6, sm: 4, md: 2 }} key={i}>
              <StatCardSkeleton />
            </Grid>
          ))
        ) : (
          [
            { label: 'Total Events', value: summary.total, color: '#0F172A', icon: <FolderCopy fontSize="small" /> },
            { label: 'Copied', value: summary.copied, color: '#2563EB', icon: <ContentCopy fontSize="small" /> },
            { label: 'Cut / Moved', value: summary.cut, color: '#D97706', icon: <ContentCut fontSize="small" /> },
            { label: 'Created', value: summary.created, color: '#059669', icon: <NoteAdd fontSize="small" /> },
            { label: 'Edited / Saved', value: summary.modified, color: '#0284C7', icon: <EditNote fontSize="small" /> },
            { label: 'Deleted', value: summary.deleted, color: '#DC2626', icon: <DeleteOutlined fontSize="small" /> },
          ].map((kpi) => (
            <Grid size={{ xs: 6, sm: 4, md: 2 }} key={kpi.label}>
              <Card sx={{ border: '1px solid #E2E8F0' }}>
                <CardContent sx={{ p: 1.5, '&:last-child': { pb: 1.5 }, display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                  <Box>
                    <Typography variant="caption" color="text.secondary" sx={{ fontWeight: 600, display: 'block' }}>
                      {kpi.label}
                    </Typography>
                    <Typography variant="h6" sx={{ fontWeight: 800, color: kpi.color }}>
                      {kpi.value.toLocaleString()}
                    </Typography>
                  </Box>
                  <Box sx={{ color: kpi.color, opacity: 0.75 }}>{kpi.icon}</Box>
                </CardContent>
              </Card>
            </Grid>
          ))
        )}
      </Grid>

      {/* Filters Bar */}
      <Card sx={{ mb: 2, border: '1px solid #E2E8F0' }}>
        <CardContent sx={{ p: 1.5, '&:last-child': { pb: 1.5 } }}>
          <Box sx={{ display: 'flex', flexWrap: 'wrap', gap: 1.25, alignItems: 'center' }}>
            <FormControl size="small" sx={{ minWidth: 160 }}>
              <InputLabel>Team</InputLabel>
              <Select value={selectedTeam} label="Team" onChange={(e) => handleTeamChange(e.target.value)}>
                <MenuItem value="all">All Teams</MenuItem>
                <MenuItem value="unassigned">Unassigned</MenuItem>
                {teams.map((t) => (
                  <MenuItem key={t.id} value={t.id}>{t.name}</MenuItem>
                ))}
              </Select>
            </FormControl>

            <FormControl size="small" sx={{ minWidth: 185 }}>
              <InputLabel>Endpoint</InputLabel>
              <Select
                value={selectedDevice}
                label="Endpoint"
                onChange={(e) => { setSelectedDevice(e.target.value); setPage(1); }}
              >
                <MenuItem value="all">All Endpoints</MenuItem>
                {filteredEndpoints.map((d) => (
                  <MenuItem key={d.id} value={d.id}>
                    {d.custom_user_name ? `${d.custom_user_name} (${d.hostname})` : d.hostname}
                  </MenuItem>
                ))}
              </Select>
            </FormControl>

            <FormControl size="small" sx={{ minWidth: 130 }}>
              <InputLabel>Action</InputLabel>
              <Select
                value={selectedAction}
                label="Action"
                onChange={(e) => { setSelectedAction(e.target.value); setPage(1); }}
              >
                <MenuItem value="ALL">All Actions</MenuItem>
                <MenuItem value="COPY">Copied</MenuItem>
                <MenuItem value="CUT">Cut / Moved</MenuItem>
                <MenuItem value="CREATE">Created</MenuItem>
                <MenuItem value="MODIFY">Edited / Saved</MenuItem>
                <MenuItem value="DELETE">Deleted</MenuItem>
                <MenuItem value="RENAME">Renamed</MenuItem>
              </Select>
            </FormControl>

            <TextField
              size="small"
              label="From"
              type="date"
              value={startDate}
              onChange={(e) => { setStartDate(e.target.value); setPage(1); }}
              sx={{ width: 140 }}
              slotProps={{ inputLabel: { shrink: true } }}
            />
            <TextField
              size="small"
              label="To"
              type="date"
              value={endDate}
              onChange={(e) => { setEndDate(e.target.value); setPage(1); }}
              sx={{ width: 140 }}
              slotProps={{ inputLabel: { shrink: true } }}
            />

            <TextField
              size="small"
              placeholder="Search file name or path..."
              value={search}
              onChange={(e) => { setSearch(e.target.value); setPage(1); }}
              sx={{ flex: 1, minWidth: 200 }}
              slotProps={{
                input: {
                  startAdornment: (
                    <InputAdornment position="start">
                      <Search fontSize="small" sx={{ color: 'text.secondary' }} />
                    </InputAdornment>
                  ),
                },
              }}
            />

            {(selectedTeam !== 'all' || selectedDevice !== 'all' || selectedAction !== 'ALL' || search || startDate || endDate) && (
              <Button
                size="small"
                variant="text"
                onClick={() => {
                  setSelectedTeam('all');
                  setSelectedDevice('all');
                  setSelectedAction('ALL');
                  setSearch('');
                  setStartDate('');
                  setEndDate('');
                  setPage(1);
                }}
              >
                Clear
              </Button>
            )}
          </Box>
        </CardContent>
      </Card>

      {/* Table */}
      <Card sx={{ border: '1px solid #E2E8F0' }}>
        <TableContainer>
          <Table size="small" stickyHeader>
            <TableHead>
              <TableRow sx={{ bgcolor: '#F8FAFC' }}>
                <TableCell sx={{ fontWeight: 700 }}>Time</TableCell>
                <TableCell sx={{ fontWeight: 700 }}>Endpoint / User</TableCell>
                <TableCell sx={{ fontWeight: 700 }}>Team</TableCell>
                <TableCell sx={{ fontWeight: 700 }}>Action</TableCell>
                <TableCell sx={{ fontWeight: 700 }}>File Name</TableCell>
                <TableCell sx={{ fontWeight: 700 }} align="right">Size</TableCell>
                <TableCell sx={{ fontWeight: 700 }}>Source Location</TableCell>
                <TableCell sx={{ fontWeight: 700 }}>Destination / Pasted Location</TableCell>
              </TableRow>
            </TableHead>
            <TableBody>
              {loading ? (
                <TableRowsSkeleton rows={8} columns={8} />
              ) : items.length === 0 ? (
                <TableRow>
                  <TableCell colSpan={8} align="center" sx={{ py: 6 }}>
                    <FolderCopy sx={{ fontSize: 38, color: 'text.disabled', mb: 1 }} />
                    <Typography variant="body2" color="text.secondary">
                      No file activity logs found for the selected filters.
                    </Typography>
                  </TableCell>
                </TableRow>
              ) : (
                items.map((row) => {
                  const st = ACTION_STYLE[row.action] || { label: row.action, color: '#475569', bg: 'rgba(100,116,139,0.1)' };
                  return (
                    <TableRow key={row.id} hover>
                      <TableCell sx={{ fontSize: '0.72rem', whiteSpace: 'nowrap', color: 'text.secondary' }}>
                        {new Date(row.occurred_at).toLocaleString()}
                      </TableCell>
                      <TableCell>
                        <Typography variant="body2" sx={{ fontWeight: 600, fontSize: '0.75rem' }}>
                          {row.user_identity}
                        </Typography>
                        <Typography variant="caption" color="text.secondary" sx={{ fontSize: '0.65rem' }}>
                          {row.hostname}
                        </Typography>
                      </TableCell>
                      <TableCell sx={{ fontSize: '0.72rem' }}>{row.team_name}</TableCell>
                      <TableCell>
                        <Chip
                          label={st.label}
                          size="small"
                          icon={
                            row.action === 'RENAME' ? (
                              <DriveFileRenameOutline sx={{ fontSize: '12px !important', color: `${st.color} !important` }} />
                            ) : undefined
                          }
                          sx={{
                            height: 20,
                            fontSize: '0.64rem',
                            fontWeight: 700,
                            bgcolor: st.bg,
                            color: st.color,
                          }}
                        />
                      </TableCell>
                      <TableCell sx={{ maxWidth: 200 }}>
                        <Box sx={{ display: 'flex', alignItems: 'center', gap: 0.6 }}>
                          {row.is_directory ? (
                            <Folder sx={{ fontSize: 15, color: '#F59E0B', flexShrink: 0 }} />
                          ) : (
                            <InsertDriveFile sx={{ fontSize: 15, color: '#64748B', flexShrink: 0 }} />
                          )}
                          <Tooltip title={row.file_name}>
                            <Typography variant="body2" noWrap sx={{ fontWeight: 600, fontSize: '0.74rem' }}>
                              {row.file_name}
                            </Typography>
                          </Tooltip>
                        </Box>
                      </TableCell>
                      <TableCell align="right" sx={{ fontSize: '0.72rem', whiteSpace: 'nowrap', color: 'text.secondary' }}>
                        {fmtFileSize(row.file_size_bytes, row.is_directory)}
                      </TableCell>
                      <TableCell sx={{ maxWidth: 240 }}>
                        <Tooltip title={row.source_path}>
                          <Typography variant="caption" noWrap sx={{ display: 'block', fontFamily: 'monospace', fontSize: '0.68rem', color: '#334155' }}>
                            {row.source_path}
                          </Typography>
                        </Tooltip>
                      </TableCell>
                      <TableCell sx={{ maxWidth: 240 }}>
                        {row.destination_path ? (
                          <Tooltip title={row.destination_path}>
                            <Typography variant="caption" noWrap sx={{ display: 'block', fontFamily: 'monospace', fontSize: '0.68rem', color: '#059669', fontWeight: 600 }}>
                              {row.destination_path}
                            </Typography>
                          </Tooltip>
                        ) : (
                          <Typography variant="caption" color="text.disabled">—</Typography>
                        )}
                      </TableCell>
                    </TableRow>
                  );
                })
              )}
            </TableBody>
          </Table>
        </TableContainer>

        <Box sx={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', flexWrap: 'wrap', gap: 1, px: 2, py: 1, borderTop: '1px solid #E2E8F0', bgcolor: '#F8FAFC' }}>
          <Box sx={{ display: 'flex', alignItems: 'center', gap: 1.5 }}>
            <Typography variant="caption" color="text.secondary">
              {total === 0
                ? 'Showing 0 events'
                : `Showing ${(page - 1) * pageSize + 1}–${Math.min(page * pageSize, total)} of ${total.toLocaleString()} events`}
            </Typography>
            <FormControl size="small" sx={{ minWidth: 95 }}>
              <Select
                value={pageSize}
                onChange={(e) => { setPageSize(Number(e.target.value)); setPage(1); }}
                sx={{ fontSize: '0.72rem', height: 28 }}
              >
                <MenuItem value={25}>25 / page</MenuItem>
                <MenuItem value={50}>50 / page</MenuItem>
                <MenuItem value={100}>100 / page</MenuItem>
              </Select>
            </FormControl>
          </Box>
          <Pagination
            count={totalPages}
            page={page}
            onChange={(_, v) => setPage(v)}
            size="small"
            color="primary"
            showFirstButton
            showLastButton
          />
        </Box>
      </Card>
    </Box>
  );
}
