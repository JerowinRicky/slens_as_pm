import { Box, Typography } from '@mui/material';

interface LoadingScreenProps {
  message?: string;
}

export default function LoadingScreen({ message = 'Loading EMP Console...' }: LoadingScreenProps) {
  return (
    <Box
      sx={{
        position: 'fixed',
        top: 0,
        left: 0,
        width: '100vw',
        height: '100vh',
        bgcolor: '#F8FAFC',
        display: 'flex',
        flexDirection: 'column',
        alignItems: 'center',
        justifyContent: 'center',
        zIndex: 9999,
        gap: 2,
      }}
    >
      <Box
        sx={{
          width: 140,
          height: 140,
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
          color: '#13368A', // Deep Blue
          textTransform: 'uppercase',
          fontSize: '0.72rem',
          opacity: 0.8,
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
