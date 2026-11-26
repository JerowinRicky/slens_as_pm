import { Box, Typography } from '@mui/material';

interface LoadingOverlayProps {
  message?: string;
}

export default function LoadingOverlay({ message = 'Loading...' }: LoadingOverlayProps) {
  return (
    <Box
      sx={{
        position: 'absolute',
        inset: 0,
        zIndex: 10,
        display: 'flex',
        flexDirection: 'column',
        alignItems: 'center',
        justifyContent: 'center',
        gap: 1.5,
        backdropFilter: 'blur(6px)',
        WebkitBackdropFilter: 'blur(6px)',
        bgcolor: 'rgba(255, 255, 255, 0.7)',
        borderRadius: 1,
      }}
    >
      <Box
        sx={{
          width: 88,
          height: 88,
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'center',
          animation: 'pulse 2s infinite ease-in-out',
          '@keyframes pulse': {
            '0%, 100%': { transform: 'scale(0.98)', opacity: 0.95 },
            '50%': { transform: 'scale(1.02)', opacity: 1 },
          },
        }}
        dangerouslySetInnerHTML={{
          __html: `
            <lottie-player
              src="/logo_animation/logo.json"
              background="transparent"
              speed="1.2"
              style="width: 100%; height: 100%;"
              loop
              autoplay
            ></lottie-player>
          `,
        }}
      />
      <Typography
        variant="body2"
        sx={{
          fontWeight: 600,
          letterSpacing: '0.1em',
          color: '#13368A',
          textTransform: 'uppercase',
          fontSize: '0.7rem',
          opacity: 0.85,
          fontFamily: '"Poppins", sans-serif !important',
          animation: 'fadeInOut 1.5s infinite ease-in-out',
          '@keyframes fadeInOut': {
            '0%, 100%': { opacity: 0.5 },
            '50%': { opacity: 1 },
          },
        }}
      >
        {message}
      </Typography>
    </Box>
  );
}
