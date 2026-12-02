import { Box, Card, CardContent, Skeleton, TableRow, TableCell } from '@mui/material';

export function StatCardSkeleton() {
  return (
    <Card sx={{ height: '100%' }}>
      <CardContent sx={{ p: 1.5 }}>
        <Box sx={{ display: 'flex', alignItems: 'flex-start', justifyContent: 'space-between' }}>
          <Box sx={{ width: '100%' }}>
            <Skeleton variant="text" width="55%" height={14} sx={{ mb: 0.5 }} />
            <Skeleton variant="text" width="35%" height={30} />
            <Skeleton variant="text" width="65%" height={12} sx={{ mt: 0.5 }} />
          </Box>
          <Skeleton variant="circular" width={36} height={36} sx={{ flexShrink: 0, ml: 1 }} />
        </Box>
      </CardContent>
    </Card>
  );
}

export function ChartCardSkeleton({ height = 260, showTitle = true }: { height?: number; showTitle?: boolean }) {
  return (
    <Card sx={{ height }}>
      <CardContent>
        {showTitle && <Skeleton variant="text" width="40%" height={20} sx={{ mb: 1.5 }} />}
        <Skeleton variant="rounded" width="100%" height={height - 70} />
      </CardContent>
    </Card>
  );
}

export function ListRowsSkeleton({ count = 5 }: { count?: number }) {
  return (
    <>
      {Array.from({ length: count }).map((_, i) => (
        <Box
          key={i}
          sx={{
            display: 'flex', alignItems: 'center', gap: 1.5, py: 1,
            borderBottom: '1px solid #F1F5F9',
            '&:last-child': { borderBottom: 'none' },
          }}
        >
          <Skeleton variant="circular" width={8} height={8} sx={{ flexShrink: 0 }} />
          <Box sx={{ flex: 1, minWidth: 0 }}>
            <Skeleton variant="text" width="45%" height={16} />
            <Skeleton variant="text" width="30%" height={12} />
          </Box>
          <Skeleton variant="rounded" width={48} height={16} />
        </Box>
      ))}
    </>
  );
}

export function TableRowsSkeleton({ columns, rows = 6 }: { columns: number; rows?: number }) {
  return (
    <>
      {Array.from({ length: rows }).map((_, r) => (
        <TableRow key={r}>
          {Array.from({ length: columns }).map((_, c) => (
            <TableCell key={c}>
              <Skeleton variant="text" width={c === 0 ? '80%' : '55%'} height={18} />
            </TableCell>
          ))}
        </TableRow>
      ))}
    </>
  );
}

export function FormFieldSkeleton({ height = 40, sx }: { height?: number; sx?: object }) {
  return <Skeleton variant="rounded" width="100%" height={height} sx={{ mb: 2, ...sx }} />;
}

export function ChipListSkeleton({ count = 4 }: { count?: number }) {
  return (
    <Box sx={{ display: 'flex', flexWrap: 'wrap', gap: 1 }}>
      {Array.from({ length: count }).map((_, i) => (
        <Skeleton key={i} variant="rounded" width={70 + (i % 3) * 20} height={24} sx={{ borderRadius: 4 }} />
      ))}
    </Box>
  );
}

export function PolicyCardSkeleton() {
  return (
    <Card sx={{ mb: 1.5 }}>
      <CardContent sx={{ p: 1.5 }}>
        <Box sx={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', mb: 1 }}>
          <Skeleton variant="text" width="40%" height={20} />
          <Skeleton variant="rounded" width={90} height={18} />
        </Box>
        <Skeleton variant="text" width="100%" height={1} sx={{ mb: 1 }} />
        <Box sx={{ display: 'flex', gap: 1.5 }}>
          <Skeleton variant="text" width={70} height={14} />
          <Skeleton variant="text" width={70} height={14} />
          <Skeleton variant="text" width={90} height={14} />
          <Skeleton variant="text" width={90} height={14} />
        </Box>
      </CardContent>
    </Card>
  );
}

export function AppShellSkeleton() {
  return (
    <Box sx={{ display: 'flex', minHeight: '100vh', bgcolor: '#F8FAFC' }}>
      {/* Sidebar Skeleton */}
      <Box
        sx={{
          width: 215,
          flexShrink: 0,
          bgcolor: '#ffffff',
          borderRight: '1px solid #E2E8F0',
          p: 1.5,
          display: { xs: 'none', sm: 'flex' },
          flexDirection: 'column',
          gap: 1.5,
        }}
      >
        <Box sx={{ display: 'flex', justifyContent: 'center', py: 1 }}>
          <Skeleton variant="rounded" width={120} height={28} />
        </Box>
        <Box sx={{ display: 'flex', flexDirection: 'column', gap: 1, flex: 1 }}>
          {Array.from({ length: 9 }).map((_, i) => (
            <Skeleton key={i} variant="rounded" height={34} sx={{ borderRadius: '10px' }} />
          ))}
        </Box>
        <Skeleton variant="rounded" height={44} sx={{ borderRadius: '10px' }} />
      </Box>

      {/* Main Content Skeleton */}
      <Box sx={{ flexGrow: 1, p: 2 }}>
        <Skeleton variant="text" width={200} height={32} sx={{ mb: 2 }} />
        <Box
          sx={{
            display: 'grid',
            gridTemplateColumns: { xs: '1fr', sm: 'repeat(2, 1fr)', md: 'repeat(4, 1fr)' },
            gap: 1.5,
            mb: 2,
          }}
        >
          {Array.from({ length: 4 }).map((_, i) => (
            <StatCardSkeleton key={i} />
          ))}
        </Box>
        <Box
          sx={{
            display: 'grid',
            gridTemplateColumns: { xs: '1fr', md: '2fr 1fr' },
            gap: 1.5,
          }}
        >
          <ChartCardSkeleton height={280} />
          <ChartCardSkeleton height={280} />
        </Box>
      </Box>
    </Box>
  );
}
