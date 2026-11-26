import { createTheme } from '@mui/material/styles';

const theme = createTheme({
  palette: {
    mode: 'light',
    primary: {
      main: '#13368A',
      light: '#2a55bd',
      dark: '#0a1d4c',
      contrastText: '#ffffff',
    },
    secondary: {
      main: '#13368A',
      light: '#2a55bd',
      dark: '#0a1d4c',
      contrastText: '#ffffff',
    },
    success: {
      main: '#10B981',
      light: '#34D399',
      dark: '#059669',
    },
    warning: {
      main: '#F59E0B',
      light: '#FBBF24',
      dark: '#D97706',
    },
    error: {
      main: '#EF4444',
      light: '#F87171',
      dark: '#DC2626',
    },
    background: {
      default: '#F8FAFC',
      paper: '#ffffff',   // White paper/cards
    },
    text: {
      primary: '#0F172A',
      secondary: '#475569',
    },
    divider: 'rgba(19, 54, 138, 0.08)',
  },
  typography: {
    fontFamily: '"Poppins", sans-serif',
    fontSize: 12,
    h4: {
      fontWeight: 700,
      letterSpacing: '-0.01em',
      fontFamily: '"Poppins", sans-serif',
      fontSize: '1.25rem',
    },
    h5: {
      fontWeight: 700,
      letterSpacing: '-0.01em',
      fontFamily: '"Poppins", sans-serif',
      fontSize: '1.05rem',
    },
    h6: {
      fontWeight: 600,
      letterSpacing: '0em',
      fontFamily: '"Poppins", sans-serif',
      fontSize: '0.9rem',
    },
    subtitle1: {
      fontWeight: 600,
      fontSize: '0.8rem',
      fontFamily: '"Poppins", sans-serif',
    },
    subtitle2: {
      fontWeight: 600,
      fontSize: '0.72rem',
      fontFamily: '"Poppins", sans-serif',
    },
    body1: {
      fontFamily: '"Poppins", sans-serif',
      fontSize: '0.8rem',
      lineHeight: 1.45,
    },
    body2: {
      fontFamily: '"Poppins", sans-serif',
      fontSize: '0.72rem',
      lineHeight: 1.4,
    },
    caption: {
      fontFamily: '"Poppins", sans-serif',
      fontSize: '0.66rem',
      lineHeight: 1.3,
    },
    button: {
      textTransform: 'none',
      fontWeight: 600,
      letterSpacing: '0.01em',
      fontFamily: '"Poppins", sans-serif',
      fontSize: '0.72rem',
    },
  },
  shape: {
    borderRadius: 8,
  },
  components: {
    MuiCard: {
      defaultProps: {
        elevation: 0,
      },
      styleOverrides: {
        root: {
          backgroundColor: '#ffffff',
          border: '1px solid rgba(19, 54, 138, 0.08)',
          boxShadow: '0 2px 6px rgba(19, 54, 138, 0.03)',
          transition: 'all 0.2s ease-in-out',
          '&:hover': {
            boxShadow: '0 4px 12px rgba(19, 54, 138, 0.06)',
            borderColor: 'rgba(19, 54, 138, 0.16)',
          },
        },
      },
    },
    MuiCardContent: {
      styleOverrides: {
        root: {
          padding: '12px !important',
          '&:last-child': {
            paddingBottom: '12px !important',
          },
        },
      },
    },
    MuiButton: {
      defaultProps: {
        size: 'small',
        disableElevation: true,
      },
      styleOverrides: {
        root: {
          borderRadius: 6,
          padding: '4px 12px',
          fontWeight: 600,
          transition: 'all 0.15s ease-in-out',
        },
        contained: {
          backgroundColor: '#13368A',
          color: '#ffffff',
          border: '1px solid transparent',
          '&:hover': {
            backgroundColor: '#0a1d4c',
          },
        },
        outlined: {
          borderColor: 'rgba(19, 54, 138, 0.25)',
          color: '#13368A',
          '&:hover': {
            borderColor: '#13368A',
            backgroundColor: 'rgba(19, 54, 138, 0.04)',
          },
        },
        text: {
          color: '#13368A',
          '&:hover': {
            backgroundColor: 'rgba(19, 54, 138, 0.04)',
          },
        },
      },
    },
    MuiChip: {
      defaultProps: {
        size: 'small',
      },
      styleOverrides: {
        root: {
          borderRadius: 4,
          fontWeight: 600,
          height: 20,
          fontSize: '0.68rem',
        },
      },
    },
    MuiTextField: {
      defaultProps: {
        size: 'small',
        variant: 'outlined',
      },
    },
    MuiFormControl: {
      defaultProps: {
        size: 'small',
      },
    },
    MuiSelect: {
      defaultProps: {
        size: 'small',
      },
    },
    MuiInputLabel: {
      styleOverrides: {
        root: {
          fontSize: '0.75rem',
        },
      },
    },
    MuiOutlinedInput: {
      styleOverrides: {
        root: {
          fontSize: '0.75rem',
          borderRadius: 6,
          '& .MuiOutlinedInput-notchedOutline': {
            borderColor: 'rgba(19, 54, 138, 0.15)',
          },
          '&:hover .MuiOutlinedInput-notchedOutline': {
            borderColor: 'rgba(19, 54, 138, 0.3)',
          },
          '&.Mui-focused .MuiOutlinedInput-notchedOutline': {
            borderColor: '#13368A',
          },
        },
      },
    },
    MuiTableHead: {
      styleOverrides: {
        root: {
          '& .MuiTableCell-root': {
            background: 'rgba(19, 54, 138, 0.05)',
            color: '#13368A',
            fontWeight: 700,
            textTransform: 'uppercase',
            fontSize: '0.68rem',
            letterSpacing: 0.8,
            borderBottom: '1px solid rgba(19, 54, 138, 0.1)',
          },
        },
      },
    },
    MuiTableCell: {
      styleOverrides: {
        root: {
          padding: '6px 10px',
          fontSize: '0.72rem',
          borderBottom: '1px solid rgba(19, 54, 138, 0.06)',
        },
      },
    },
  },
});

export default theme;
