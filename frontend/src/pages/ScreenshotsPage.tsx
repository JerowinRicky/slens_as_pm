import { useCallback, useEffect, useState } from 'react';
import {
  Box, Typography, Card, Chip, Skeleton, Tooltip,
  IconButton, Dialog, DialogTitle, DialogContent,
  Grid, Avatar, List, ListItemButton,
  ListItemAvatar, ListItemText, Button, CircularProgress, Pagination,
} from '@mui/material';
import {
  CameraAlt, Close, ZoomIn, Download,
  Computer, AccessTime, Person, Refresh,
  HideImage,
} from '@mui/icons-material';
import { ListRowsSkeleton } from '../components/Skeletons';

const API_BASE = import.meta.env.VITE_API_URL ?? 'http://localhost:8000';

function getToken() {
  return localStorage.getItem('access_token') ?? '';
}

// ── Types ─────────────────────────────────────────────────────────────────────

interface ScreenshotItem {
  id: string;
  device_id: string;
  device_hostname: string;
  user_identity: string;
  captured_at: string;
  trigger_type: string;
  blur_level: number;
  file_size_bytes: number;
  url: string;
}

interface ScreenshotResponse {
  total: number;
  page: number;
  page_size: number;
  items: ScreenshotItem[];
}

// ── Helpers ───────────────────────────────────────────────────────────────────

const TRIGGER_STYLE: Record<string, { color: string; bg: string }> = {
  Interval:  { color: '#3B82F6', bg: 'rgba(59,130,246,0.1)' },
  AppSwitch: { color: '#8B5CF6', bg: 'rgba(139,92,246,0.1)' },
  Alert:     { color: '#EF4444', bg: 'rgba(239,68,68,0.1)' },
  OnDemand:  { color: '#10B981', bg: 'rgba(16,185,129,0.1)' },
};

function fmt(iso: string) {
  return new Date(iso).toLocaleString(undefined, {
    month: 'short', day: '2-digit',
    hour: '2-digit', minute: '2-digit',
    hour12: false,
  });
}

function fmtBytes(b: number) {
  if (b < 1024) return `${b} B`;
  if (b < 1024 * 1024) return `${(b / 1024).toFixed(1)} KB`;
  return `${(b / (1024 * 1024)).toFixed(1)} MB`;
}

function initials(name: string) {
  return name
    .split(/[\s@._-]+/)
    .filter(Boolean)
    .slice(0, 2)
    .map((p) => p[0].toUpperCase())
    .join('');
}

// ── Avatar colour keyed by name (deterministic) ────────────────────────────

const AVATAR_PALETTE = [
  '#2563EB', '#7C3AED', '#0891B2', '#059669',
  '#D97706', '#1D4ED8', '#6D28D9', '#047857',
];
function avatarColor(name: string) {
  let hash = 0;
  for (let i = 0; i < name.length; i++) hash = name.charCodeAt(i) + ((hash << 5) - hash);
  return AVATAR_PALETTE[Math.abs(hash) % AVATAR_PALETTE.length];
}

// ── Screenshot Card ───────────────────────────────────────────────────────────

function ScreenshotCard({
  item,
  onOpen,
}: {
  item: ScreenshotItem;
  onOpen: (s: ScreenshotItem) => void;
}) {
  const [errored, setErrored] = useState(false);
  const [loaded, setLoaded] = useState(false);
  const [hovered, setHovered] = useState(false);
  const ts = TRIGGER_STYLE[item.trigger_type] ?? { color: '#64748B', bg: 'rgba(100,116,139,0.1)' };

  return (
    <Card
      onClick={() => onOpen(item)}
      onMouseEnter={() => setHovered(true)}
      onMouseLeave={() => setHovered(false)}
      sx={{
        cursor: 'pointer',
        borderRadius: 3,
        overflow: 'hidden',
        border: '1px solid #E2E8F0',
        transition: 'transform 0.16s, box-shadow 0.16s',
        '&:hover': {
          transform: 'translateY(-3px)',
          boxShadow: '0 8px 24px rgba(15, 23, 42, 0.08)',
        },
      }}
    >
      {/* Thumbnail */}
      <Box sx={{ position: 'relative', bgcolor: '#0F172A', height: 148, overflow: 'hidden' }}>
        {!loaded && !errored && (
          <Skeleton
            variant="rectangular"
            width="100%"
            height={148}
            sx={{ bgcolor: '#1E293B', transform: 'none' }}
          />
        )}
        {errored ? (
          <Box sx={{ height: 148, display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center', gap: 1, color: '#94A3B8' }}>
            <HideImage sx={{ fontSize: 30 }} />
            <Typography variant="caption" sx={{ color: '#94A3B8' }}>No preview</Typography>
          </Box>
        ) : (
          <img
            src={item.url}
            alt=""
            style={{
              width: '100%',
              height: '148px',
              objectFit: 'contain',
              display: loaded ? 'block' : 'none',
              filter: item.blur_level > 0 ? `blur(${item.blur_level}px)` : undefined,
            }}
            onLoad={() => setLoaded(true)}
            onError={() => { setErrored(true); setLoaded(true); }}
          />
        )}

        {/* Trigger badge */}
        <Chip
          label={item.trigger_type}
          size="small"
          sx={{
            position: 'absolute', top: 6, right: 6,
            height: 16, fontSize: '0.58rem', fontWeight: 700,
            bgcolor: ts.bg, color: ts.color,
            border: `1px solid ${ts.color}30`,
            '& .MuiChip-label': { px: 0.75 },
          }}
        />

        {/* Hover overlay — driven by React state, not CSS ancestor selector */}
        <Box
          sx={{
            position: 'absolute', inset: 0,
            display: 'flex', alignItems: 'center', justifyContent: 'center',
            bgcolor: 'rgba(37, 99, 235, 0.28)',
            opacity: hovered ? 1 : 0,
            transition: 'opacity 0.16s',
            pointerEvents: 'none',
          }}
        >
          <ZoomIn sx={{ fontSize: 36, color: '#fff', filter: 'drop-shadow(0 2px 4px rgba(0,0,0,0.5))' }} />
        </Box>
      </Box>

      {/* Meta */}
      <Box sx={{ px: 1.25, py: 0.875 }}>
        <Typography variant="caption" sx={{ fontWeight: 600, display: 'flex', alignItems: 'center', gap: 0.5, color: 'text.primary', whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' }}>
          <Computer sx={{ fontSize: 11, color: '#2563EB', flexShrink: 0 }} />
          {item.device_hostname}
        </Typography>
        <Typography variant="caption" color="text.secondary" sx={{ display: 'flex', alignItems: 'center', gap: 0.5, fontSize: '0.65rem', mt: 0.2 }}>
          <AccessTime sx={{ fontSize: 10 }} />
          {fmt(item.captured_at)}
        </Typography>
      </Box>
    </Card>
  );
}


// ── Lightbox ──────────────────────────────────────────────────────────────────

function Lightbox({ item, onClose }: { item: ScreenshotItem | null; onClose: () => void }) {
  if (!item) return null;
  const ts = TRIGGER_STYLE[item.trigger_type] ?? { color: '#64748B', bg: 'rgba(100,116,139,0.1)' };

  return (
    <Dialog open onClose={onClose} maxWidth="lg" fullWidth>
      <DialogTitle sx={{ m: 0, p: 2, display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
        <Box sx={{ display: 'flex', alignItems: 'center', gap: 1.5, overflow: 'hidden' }}>
          <CameraAlt sx={{ color: '#2563EB', fontSize: 18, flexShrink: 0 }} />
          <Box sx={{ overflow: 'hidden' }}>
            <Typography variant="subtitle2" sx={{ fontWeight: 700, lineHeight: 1.2 }}>
              {item.device_hostname}
            </Typography>
            <Typography variant="caption" color="text.secondary">
              {fmt(item.captured_at)} &nbsp;·&nbsp; {fmtBytes(item.file_size_bytes)}
            </Typography>
          </Box>
          <Chip
            label={item.trigger_type}
            size="small"
            sx={{ height: 18, fontSize: '0.6rem', fontWeight: 700, bgcolor: ts.bg, color: ts.color, border: `1px solid ${ts.color}30`, flexShrink: 0 }}
          />
        </Box>
        <Box sx={{ display: 'flex', gap: 0.5, flexShrink: 0 }}>
          <Tooltip title="Download">
            <IconButton size="small" component="a" href={item.url} download target="_blank" sx={{ color: 'text.secondary' }}>
              <Download fontSize="small" />
            </IconButton>
          </Tooltip>
          <IconButton onClick={onClose} size="small" sx={{ color: 'text.secondary' }}>
            <Close fontSize="small" />
          </IconButton>
        </Box>
      </DialogTitle>

      <DialogContent sx={{ p: 0, bgcolor: '#0d1117', lineHeight: 0 }}>
        <img
          src={item.url}
          alt="Screenshot"
          style={{
            width: '100%', maxHeight: '70vh', objectFit: 'contain', display: 'block',
            filter: item.blur_level > 0 ? `blur(${item.blur_level}px)` : undefined,
          }}
        />
      </DialogContent>

      {/* Details footer */}
      <Box sx={{ px: 2.5, py: 1.5, display: 'flex', gap: 3, flexWrap: 'wrap', borderTop: '1px solid rgba(0,0,0,0.08)' }}>
        {[
          { icon: <Person sx={{ fontSize: 13, color: '#8B5CF6' }} />, label: item.user_identity },
          { icon: <Computer sx={{ fontSize: 13, color: '#2563EB' }} />, label: item.device_hostname },
          { icon: <AccessTime sx={{ fontSize: 13, color: '#10B981' }} />, label: new Date(item.captured_at).toLocaleString() },
        ].map(({ icon, label }) => (
          <Box key={label} sx={{ display: 'flex', alignItems: 'center', gap: 0.75 }}>
            {icon}
            <Typography variant="caption" color="text.secondary">{label}</Typography>
          </Box>
        ))}
        {item.blur_level > 0 && (
          <Chip label={`Blur ${item.blur_level}px`} size="small" sx={{ height: 18, fontSize: '0.6rem', bgcolor: 'rgba(245,158,11,0.1)', color: '#F59E0B', border: '1px solid rgba(245,158,11,0.25)' }} />
        )}
      </Box>
    </Dialog>
  );
}

// ── Main Page ─────────────────────────────────────────────────────────────────

interface DeviceScreenshotSummary {
  device_id: string;
  device_hostname: string;
  user_identity: string;
  count: number;
}

const PAGE_SIZE = 48;

export default function ScreenshotsPage() {
  const [deviceUsers, setDeviceUsers] = useState<DeviceScreenshotSummary[]>([]);
  const [pageItems, setPageItems] = useState<ScreenshotItem[]>([]);
  const [total, setTotal] = useState(0);
  const [deviceTotal, setDeviceTotal] = useState(0);
  const [page, setPage] = useState(1);

  const [loadingInitial, setLoadingInitial] = useState(true);
  const [loadingShots, setLoadingShots] = useState(false);
  const [refreshing, setRefreshing] = useState(false);

  const [selectedDeviceId, setSelectedDeviceId] = useState<string | null>(null);
  const [lightbox, setLightbox] = useState<ScreenshotItem | null>(null);

  const fetchDevicesSummary = useCallback(async (isRefresh = false) => {
    if (isRefresh) setRefreshing(true);
    else setLoadingInitial(true);
    try {
      const res = await fetch(`${API_BASE}/api/v1/tracking/screenshots/devices`, {
        headers: { Authorization: `Bearer ${getToken()}` },
      });
      if (!res.ok) throw new Error(`Server error ${res.status}`);
      const data: { total: number; devices: DeviceScreenshotSummary[] } = await res.json();
      const list = data.devices || [];
      setDeviceUsers(list);
      setTotal(data.total || 0);
      if (list.length > 0) {
        setSelectedDeviceId((prev) =>
          prev && list.some((d) => d.device_id === prev) ? prev : list[0].device_id
        );
      } else {
        setSelectedDeviceId(null);
      }
    } catch (e) {
      console.error(e);
    } finally {
      setLoadingInitial(false);
      setRefreshing(false);
    }
  }, []);

  const fetchDeviceScreenshots = useCallback(async (deviceId: string, pageNum: number) => {
    setLoadingShots(true);
    try {
      const res = await fetch(
        `${API_BASE}/api/v1/tracking/screenshots?device_id=${encodeURIComponent(deviceId)}&page=${pageNum}&page_size=${PAGE_SIZE}`,
        { headers: { Authorization: `Bearer ${getToken()}` } }
      );
      if (!res.ok) throw new Error(`Server error ${res.status}`);
      const data: ScreenshotResponse = await res.json();
      setPageItems(data.items || []);
      setDeviceTotal(data.total || 0);
    } catch (e) {
      console.error(e);
      setPageItems([]);
      setDeviceTotal(0);
    } finally {
      setLoadingShots(false);
    }
  }, []);

  useEffect(() => { fetchDevicesSummary(); }, [fetchDevicesSummary]);

  useEffect(() => {
    if (!selectedDeviceId) {
      setPageItems([]);
      setDeviceTotal(0);
      return;
    }
    fetchDeviceScreenshots(selectedDeviceId, page);
  }, [selectedDeviceId, page, fetchDeviceScreenshots]);

  const handleSelectDevice = (deviceId: string) => {
    setSelectedDeviceId(deviceId);
    setPage(1);
  };

  const handleRefresh = () => {
    fetchDevicesSummary(true);
    if (selectedDeviceId) {
      fetchDeviceScreenshots(selectedDeviceId, page);
    }
  };

  const selectedEntry = deviceUsers.find((d) => d.device_id === selectedDeviceId) || null;
  const displayedUser = selectedEntry?.user_identity ?? '';
  const totalPages = Math.max(1, Math.ceil(deviceTotal / PAGE_SIZE));

  return (
    <Box>
      {/* ── Page header ── */}
      <Box sx={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', mb: 2 }}>
        <Typography variant="h6" sx={{ fontWeight: 700, letterSpacing: '-0.01em', color: '#0F172A' }}>
          Screenshots
        </Typography>
        <Button
          startIcon={refreshing ? <CircularProgress size={14} color="inherit" /> : <Refresh />}
          onClick={handleRefresh}
          disabled={refreshing || loadingInitial}
          variant="outlined"
          size="small"
          sx={{ py: 0.25, fontSize: '0.7rem' }}
        >
          Refresh
        </Button>
      </Box>

      {/* ── Stats row ── */}
      <Box sx={{ display: 'flex', gap: 2, mb: 2.5 }}>
        {loadingInitial ? (
          Array.from({ length: 3 }).map((_, idx) => (
            <Card
              key={idx}
              sx={{ px: 2, py: 1.25, minWidth: 130, border: '1px solid #E2E8F0', bgcolor: '#ffffff' }}
            >
              <Skeleton variant="text" width={80} height={14} sx={{ mb: 0.5 }} />
              <Skeleton variant="text" width={48} height={24} />
            </Card>
          ))
        ) : (
          [
            { label: 'Total Captures', value: total },
            { label: 'Monitored Users', value: deviceUsers.length },
            { label: 'Devices', value: deviceUsers.length },
          ].map(({ label, value }) => (
            <Card
              key={label}
              sx={{
                px: 2, py: 1.25, minWidth: 130,
                border: '1px solid #E2E8F0',
                bgcolor: '#ffffff',
              }}
            >
              <Typography variant="caption" color="text.secondary" sx={{ display: 'block', mb: 0.25 }}>{label}</Typography>
              <Typography variant="h6" sx={{ fontWeight: 700, color: '#0F172A', lineHeight: 1 }}>{value}</Typography>
            </Card>
          ))
        )}
      </Box>

      {/* ── Main split layout ── */}
      {loadingInitial ? (
        <Box sx={{ display: 'flex', gap: 2, height: 'calc(100vh - 210px)', minHeight: 380 }}>
          <Card sx={{ width: 210, flexShrink: 0, p: 1.5, border: '1px solid #E2E8F0' }}>
            <Skeleton variant="text" width={85} height={18} sx={{ mb: 1.5 }} />
            <ListRowsSkeleton count={6} />
          </Card>
          <Box sx={{ flex: 1, overflow: 'hidden' }}>
            <Grid container spacing={1.5}>
              {Array.from({ length: 8 }).map((_, idx) => (
                <Grid key={idx} size={{ xs: 12, sm: 6, md: 3 }}>
                  <Card sx={{ borderRadius: 3, overflow: 'hidden', border: '1px solid #E2E8F0' }}>
                    <Skeleton variant="rectangular" width="100%" height={148} />
                    <Box sx={{ px: 1.25, py: 0.875 }}>
                      <Skeleton variant="text" width="70%" height={16} />
                      <Skeleton variant="text" width="50%" height={12} />
                    </Box>
                  </Card>
                </Grid>
              ))}
            </Grid>
          </Box>
        </Box>
      ) : (
        <Box
          sx={{
            display: 'flex',
            gap: 2,
            height: 'calc(100vh - 210px)',
            minHeight: 380,
          }}
        >
          {/* ── Left: user list (fixed width, full height, scrolls internally) ── */}
          <Card
            sx={{
              width: 210,
              flexShrink: 0,
              display: 'flex',
              flexDirection: 'column',
              border: '1px solid #E2E8F0',
              overflow: 'hidden',
            }}
          >
            {/* Header */}
            <Box sx={{ px: 1.5, py: 1.25, borderBottom: '1px solid #E2E8F0', flexShrink: 0 }}>
              <Typography variant="caption" sx={{ fontWeight: 700, textTransform: 'uppercase', letterSpacing: '0.05em', color: '#64748B', fontSize: '0.65rem' }}>
                Users ({deviceUsers.length})
              </Typography>
            </Box>

            {/* Scrollable list */}
            {deviceUsers.length === 0 ? (
              <Box sx={{ py: 4, textAlign: 'center' }}>
                <Typography variant="caption" color="text.disabled">No users found</Typography>
              </Box>
            ) : (
              <List disablePadding sx={{ overflowY: 'auto', flex: 1 }}>
                {deviceUsers.map((entry) => {
                  const isActive = selectedDeviceId === entry.device_id;
                  return (
                    <ListItemButton
                      key={entry.device_id}
                      selected={isActive}
                      onClick={() => handleSelectDevice(entry.device_id)}
                      sx={{
                        py: 1, px: 1.5,
                        borderBottom: '1px solid #F1F5F9',
                        '&.Mui-selected': {
                          bgcolor: '#EFF6FF',
                          borderRight: '3px solid #2563EB',
                        },
                        '&.Mui-selected:hover': { bgcolor: '#DBEAFE' },
                        '&:hover': { bgcolor: '#F8FAFC' },
                      }}
                    >
                      <ListItemAvatar sx={{ minWidth: 36 }}>
                        <Avatar
                          sx={{
                            width: 28, height: 28,
                            fontSize: '0.65rem', fontWeight: 700,
                            bgcolor: avatarColor(entry.user_identity),
                            color: '#fff',
                          }}
                        >
                          {initials(entry.user_identity)}
                        </Avatar>
                      </ListItemAvatar>
                      <ListItemText
                        primary={
                          <Typography
                            variant="caption"
                            sx={{
                              fontWeight: isActive ? 700 : 500,
                              color: isActive ? '#2563EB' : 'text.primary',
                              display: 'block',
                              whiteSpace: 'nowrap',
                              overflow: 'hidden',
                              textOverflow: 'ellipsis',
                              fontSize: '0.72rem',
                            }}
                          >
                            {entry.user_identity}
                          </Typography>
                        }
                        secondary={
                          <Typography variant="caption" sx={{ fontSize: '0.6rem', color: 'text.secondary' }}>
                            {entry.count} capture{entry.count !== 1 ? 's' : ''}
                          </Typography>
                        }
                      />
                    </ListItemButton>
                  );
                })}
              </List>
            )}
          </Card>

          {/* ── Right: screenshot panel (fills remaining space, scrolls internally) ── */}
          <Card
            sx={{
              flex: 1,
              minWidth: 0,
              display: 'flex',
              flexDirection: 'column',
              border: '1px solid #E2E8F0',
              overflow: 'hidden',
            }}
          >
            {/* Panel header — sticky, never scrolls */}
            <Box
              sx={{
                px: 2, py: 1.25,
                borderBottom: '1px solid #E2E8F0',
                display: 'flex', alignItems: 'center', gap: 1.5,
                flexShrink: 0,
              }}
            >
              {displayedUser ? (
                <Avatar sx={{ width: 26, height: 26, bgcolor: avatarColor(displayedUser), fontSize: '0.62rem', fontWeight: 700 }}>
                  {initials(displayedUser)}
                </Avatar>
              ) : (
                <Person sx={{ fontSize: 18, color: 'text.disabled' }} />
              )}
              <Box>
                <Typography variant="caption" sx={{ fontWeight: 700, color: '#0F172A', display: 'block', lineHeight: 1.3 }}>
                  {displayedUser || 'Select a user'}
                </Typography>
                {displayedUser && (
                  <Typography variant="caption" color="text.secondary" sx={{ fontSize: '0.62rem' }}>
                    {deviceTotal} screenshot{deviceTotal !== 1 ? 's' : ''}
                  </Typography>
                )}
              </Box>

              {/* Trigger legend */}
              <Box sx={{ ml: 'auto', display: 'flex', gap: 1, flexWrap: 'wrap' }}>
                {Object.entries(TRIGGER_STYLE).map(([k, s]) => (
                  <Chip
                    key={k}
                    label={k}
                    size="small"
                    sx={{
                      height: 17, fontSize: '0.58rem', fontWeight: 700,
                      bgcolor: s.bg, color: s.color,
                      border: `1px solid ${s.color}30`,
                      '& .MuiChip-label': { px: 0.75 },
                    }}
                  />
                ))}
              </Box>
            </Box>

            {/* Scrollable screenshot grid */}
            <Box sx={{ p: 2, overflowY: 'auto', flex: 1 }}>
              {!displayedUser ? (
                <Box sx={{ py: 8, textAlign: 'center' }}>
                  <CameraAlt sx={{ fontSize: 42, color: 'text.disabled', mb: 1 }} />
                  <Typography color="text.secondary" sx={{ fontSize: '0.8rem' }}>
                    Select a user from the left panel to view their screenshots
                  </Typography>
                </Box>
              ) : loadingShots ? (
                <Grid container spacing={1.5}>
                  {Array.from({ length: 8 }).map((_, i) => (
                    <Grid size={{ xs: 12, sm: 6, md: 4, lg: 3 }} key={i}>
                      <Skeleton
                        variant="rectangular"
                        height={190}
                        sx={{ borderRadius: 2, bgcolor: '#F1F5F9', transform: 'none' }}
                      />
                    </Grid>
                  ))}
                </Grid>
              ) : pageItems.length === 0 ? (
                <Box sx={{ py: 8, textAlign: 'center' }}>
                  <HideImage sx={{ fontSize: 40, color: 'text.disabled', mb: 1 }} />
                  <Typography color="text.secondary" sx={{ fontSize: '0.8rem' }}>
                    No screenshots found for this user.
                  </Typography>
                </Box>
              ) : (
                <>
                  <Grid container spacing={1.5}>
                    {pageItems.map((item) => (
                      <Grid size={{ xs: 12, sm: 6, md: 4, lg: 3 }} key={item.id}>
                        <ScreenshotCard item={item} onOpen={setLightbox} />
                      </Grid>
                    ))}
                  </Grid>
                  {totalPages > 1 && (
                    <Box sx={{ display: 'flex', justifyContent: 'center', mt: 2.5 }}>
                      <Pagination
                        count={totalPages}
                        page={page}
                        onChange={(_, val) => setPage(val)}
                        color="primary"
                        size="small"
                      />
                    </Box>
                  )}
                </>
              )}
            </Box>
          </Card>
        </Box>
      )}

      {/* ── Lightbox ── */}
      <Lightbox item={lightbox} onClose={() => setLightbox(null)} />
    </Box>
  );
}
