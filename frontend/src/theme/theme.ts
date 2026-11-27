import { createTheme } from '@mui/material/styles';

const FONT_FAMILY = '"Inter", -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif';

const theme = createTheme({
  palette: {
    mode: 'light',
    primary: {
      main: '#2563EB',
      light: '#3B82F6',
      dark: '#1D4ED8',
      contrastText: '#ffffff',
    },
    secondary: {
      main: '#2563EB',
      light: '#3B82F6',
      dark: '#1D4ED8',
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
      paper: '#ffffff',
    },
    text: {
      primary: '#0F172A',
      secondary: '#64748B',
    },
    divider: '#E2E8F0',
  },
  typography: {
    fontFamily: FONT_FAMILY,
    fontSize: 12,
    h4: {
      fontWeight: 700,
      letterSpacing: '-0.02em',
      fontFamily: FONT_FAMILY,
      fontSize: '1.25rem',
      color: '#0F172A',
    },
    h5: {
      fontWeight: 700,
      letterSpacing: '-0.015em',
      fontFamily: FONT_FAMILY,
      fontSize: '1.08rem',
      color: '#0F172A',
    },
    h6: {
      fontWeight: 600,
      letterSpacing: '-0.01em',
      fontFamily: FONT_FAMILY,
      fontSize: '0.92rem',
      color: '#0F172A',
    },
    subtitle1: {
      fontWeight: 600,
      fontSize: '0.82rem',
      fontFamily: FONT_FAMILY,
      color: '#0F172A',
    },
    subtitle2: {
      fontWeight: 600,
      fontSize: '0.74rem',
      fontFamily: FONT_FAMILY,
      color: '#0F172A',
    },
    body1: {
      fontFamily: FONT_FAMILY,
      fontSize: '0.8rem',
      lineHeight: 1.5,
    },
    body2: {
      fontFamily: FONT_FAMILY,
      fontSize: '0.74rem',
      lineHeight: 1.45,
    },
    caption: {
      fontFamily: FONT_FAMILY,
      fontSize: '0.68rem',
      lineHeight: 1.35,
    },
    button: {
      textTransform: 'none',
      fontWeight: 600,
      letterSpacing: '0em',
      fontFamily: FONT_FAMILY,
      fontSize: '0.75rem',
    },
  },
  shape: {
    borderRadius: 10,
  },
  components: {
    MuiPaper: {
      styleOverrides: {
        root: {
          backgroundImage: 'none',
        },
      },
    },
    MuiCard: {
      defaultProps: {
        elevation: 0,
      },
      styleOverrides: {
        root: {
          backgroundColor: '#ffffff',
          borderRadius: 12,
          border: '1px solid #E2E8F0',
          boxShadow: '0 1px 2px rgba(15, 23, 42, 0.04)',
          transition: 'all 0.2s ease-in-out',
          '&:hover': {
            boxShadow: '0 4px 12px rgba(15, 23, 42, 0.06)',
            borderColor: '#CBD5E1',
          },
        },
      },
    },
    MuiCardContent: {
      styleOverrides: {
        root: {
          padding: '14px !important',
          '&:last-child': {
            paddingBottom: '14px !important',
          },
        },
      },
    },
    MuiDialog: {
      styleOverrides: {
        paper: {
          borderRadius: 12,
          border: '1px solid #E2E8F0',
          boxShadow: '0 20px 25px -5px rgba(15, 23, 42, 0.1), 0 8px 10px -6px rgba(15, 23, 42, 0.05)',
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
          borderRadius: 8,
          padding: '5px 12px',
          fontWeight: 600,
          transition: 'all 0.15s ease-in-out',
        },
        contained: {
          backgroundColor: '#2563EB',
          color: '#ffffff',
          border: '1px solid transparent',
          '&:hover': {
            backgroundColor: '#1D4ED8',
          },
        },
        outlined: {
          backgroundColor: '#ffffff',
          borderColor: '#E2E8F0',
          color: '#334155',
          '&:hover': {
            borderColor: '#CBD5E1',
            backgroundColor: '#F8FAFC',
          },
        },
        text: {
          color: '#2563EB',
          '&:hover': {
            backgroundColor: '#EFF6FF',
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
          borderRadius: 6,
          fontWeight: 600,
          height: 22,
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
          color: '#64748B',
        },
      },
    },
    MuiOutlinedInput: {
      styleOverrides: {
        root: {
          fontSize: '0.75rem',
          borderRadius: 8,
          backgroundColor: '#ffffff',
          '& .MuiOutlinedInput-notchedOutline': {
            borderColor: '#E2E8F0',
          },
          '&:hover .MuiOutlinedInput-notchedOutline': {
            borderColor: '#CBD5E1',
          },
          '&.Mui-focused .MuiOutlinedInput-notchedOutline': {
            borderColor: '#2563EB',
          },
        },
      },
    },
    MuiTabs: {
      styleOverrides: {
        indicator: {
          backgroundColor: '#2563EB',
        },
      },
    },
    MuiTab: {
      styleOverrides: {
        root: {
          textTransform: 'none',
          fontWeight: 600,
          color: '#64748B',
          '&.Mui-selected': {
            color: '#2563EB',
          },
        },
      },
    },
    MuiTableHead: {
      styleOverrides: {
        root: {
          '& .MuiTableCell-root': {
            background: '#F8FAFC',
            color: '#64748B',
            fontWeight: 600,
            textTransform: 'uppercase',
            fontSize: '0.66rem',
            letterSpacing: '0.06em',
            borderBottom: '1px solid #E2E8F0',
          },
        },
      },
    },
    MuiTableCell: {
      styleOverrides: {
        root: {
          padding: '8px 12px',
          fontSize: '0.74rem',
          borderBottom: '1px solid #F1F5F9',
          color: '#0F172A',
        },
      },
    },
  },
});

export default theme;
