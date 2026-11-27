--
-- PostgreSQL database dump
--

\restrict AGAmBgo2avyT6m4rHhcbLzuikdrCYQULKrZJBX6bAfa2iRggCArnq3yqyfnNqaT

-- Dumped from database version 18.0
-- Dumped by pg_dump version 18.0

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: alembic_version; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.alembic_version (
    version_num character varying(32) NOT NULL
);


ALTER TABLE public.alembic_version OWNER TO postgres;

--
-- Name: alerts; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.alerts (
    id uuid NOT NULL,
    device_id uuid NOT NULL,
    alert_type character varying(100) NOT NULL,
    severity character varying(50) NOT NULL,
    title character varying(255) NOT NULL,
    description character varying(1000),
    is_resolved boolean NOT NULL,
    resolved_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.alerts OWNER TO postgres;

--
-- Name: application_logs; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.application_logs (
    id integer NOT NULL,
    device_id uuid NOT NULL,
    user_identity character varying(255) NOT NULL,
    app_name character varying(255) NOT NULL,
    window_title character varying(500),
    executable_path character varying(1000),
    start_time timestamp with time zone NOT NULL,
    end_time timestamp with time zone NOT NULL,
    duration_seconds integer NOT NULL,
    productivity_status character varying(50) NOT NULL,
    category character varying(100) NOT NULL
);


ALTER TABLE public.application_logs OWNER TO postgres;

--
-- Name: application_logs_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.application_logs_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.application_logs_id_seq OWNER TO postgres;

--
-- Name: application_logs_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.application_logs_id_seq OWNED BY public.application_logs.id;


--
-- Name: audit_logs; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.audit_logs (
    id integer NOT NULL,
    user_id uuid,
    action character varying(100) NOT NULL,
    entity_affected character varying(100),
    details json,
    ip_address character varying(45),
    "timestamp" timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.audit_logs OWNER TO postgres;

--
-- Name: audit_logs_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.audit_logs_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.audit_logs_id_seq OWNER TO postgres;

--
-- Name: audit_logs_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.audit_logs_id_seq OWNED BY public.audit_logs.id;


--
-- Name: browser_logs; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.browser_logs (
    id integer NOT NULL,
    device_id uuid NOT NULL,
    user_identity character varying(255) NOT NULL,
    browser_name character varying(50) NOT NULL,
    url character varying(2048) NOT NULL,
    domain character varying(255) NOT NULL,
    page_title character varying(500),
    start_time timestamp with time zone NOT NULL,
    end_time timestamp with time zone NOT NULL,
    duration_seconds integer NOT NULL,
    productivity_status character varying(50) NOT NULL,
    category character varying(100) NOT NULL
);


ALTER TABLE public.browser_logs OWNER TO postgres;

--
-- Name: browser_logs_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.browser_logs_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.browser_logs_id_seq OWNER TO postgres;

--
-- Name: browser_logs_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.browser_logs_id_seq OWNED BY public.browser_logs.id;


--
-- Name: custom_roles; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.custom_roles (
    id uuid NOT NULL,
    organization_id uuid NOT NULL,
    name character varying(100) NOT NULL,
    description character varying(500),
    permissions jsonb NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.custom_roles OWNER TO postgres;

--
-- Name: departments; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.departments (
    id uuid NOT NULL,
    organization_id uuid NOT NULL,
    name character varying(255) NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.departments OWNER TO postgres;

--
-- Name: device_status; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.device_status (
    device_id uuid NOT NULL,
    is_online boolean NOT NULL,
    last_seen_at timestamp with time zone,
    "current_user" character varying(255),
    cpu_usage_percent double precision,
    ram_usage_percent double precision,
    disk_usage_percent double precision,
    public_ip character varying(45)
);


ALTER TABLE public.device_status OWNER TO postgres;

--
-- Name: devices; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.devices (
    id uuid NOT NULL,
    organization_id uuid NOT NULL,
    policy_id uuid,
    hostname character varying(255) NOT NULL,
    os_family character varying(50) NOT NULL,
    os_version character varying(100),
    cpu_model character varying(255),
    ram_bytes bigint,
    mac_address character varying(17) NOT NULL,
    agent_version character varying(50) NOT NULL,
    status character varying(50) NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    custom_user_name character varying(255),
    team_id uuid
);


ALTER TABLE public.devices OWNER TO postgres;

--
-- Name: heartbeats; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.heartbeats (
    id integer NOT NULL,
    device_id uuid NOT NULL,
    "timestamp" timestamp with time zone DEFAULT now() NOT NULL,
    cpu_usage double precision,
    ram_usage double precision,
    disk_usage double precision,
    active_user character varying(255),
    network_ip character varying(45)
);


ALTER TABLE public.heartbeats OWNER TO postgres;

--
-- Name: heartbeats_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.heartbeats_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.heartbeats_id_seq OWNER TO postgres;

--
-- Name: heartbeats_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.heartbeats_id_seq OWNED BY public.heartbeats.id;


--
-- Name: idle_logs; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.idle_logs (
    id integer NOT NULL,
    device_id uuid NOT NULL,
    user_identity character varying(255) NOT NULL,
    start_time timestamp with time zone NOT NULL,
    end_time timestamp with time zone NOT NULL,
    duration_seconds integer NOT NULL,
    reason character varying(255)
);


ALTER TABLE public.idle_logs OWNER TO postgres;

--
-- Name: idle_logs_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.idle_logs_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.idle_logs_id_seq OWNER TO postgres;

--
-- Name: idle_logs_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.idle_logs_id_seq OWNED BY public.idle_logs.id;


--
-- Name: organizations; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.organizations (
    id uuid NOT NULL,
    name character varying(255) NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.organizations OWNER TO postgres;

--
-- Name: policies; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.policies (
    id uuid NOT NULL,
    organization_id uuid NOT NULL,
    name character varying(255) NOT NULL,
    screenshot_interval_minutes integer NOT NULL,
    screenshot_quality integer NOT NULL,
    capture_screenshots boolean NOT NULL,
    idle_threshold_seconds integer NOT NULL,
    blacklisted_websites character varying[] NOT NULL,
    blacklisted_applications character varying[] NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    productive_applications character varying[] DEFAULT '{}'::character varying[] NOT NULL,
    productive_websites character varying[] DEFAULT '{}'::character varying[] NOT NULL,
    neutral_applications character varying[] DEFAULT '{}'::character varying[] NOT NULL,
    neutral_websites character varying[] DEFAULT '{}'::character varying[] NOT NULL,
    unproductive_applications character varying[] DEFAULT '{}'::character varying[] NOT NULL,
    unproductive_websites character varying[] DEFAULT '{}'::character varying[] NOT NULL
);


ALTER TABLE public.policies OWNER TO postgres;

--
-- Name: refresh_tokens; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.refresh_tokens (
    id uuid NOT NULL,
    user_id uuid NOT NULL,
    token character varying(512) NOT NULL,
    expires_at timestamp with time zone NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    is_revoked boolean NOT NULL
);


ALTER TABLE public.refresh_tokens OWNER TO postgres;

--
-- Name: report_exports; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.report_exports (
    id uuid NOT NULL,
    organization_id uuid NOT NULL,
    requested_by uuid NOT NULL,
    report_type character varying(100) NOT NULL,
    format character varying(10) NOT NULL,
    storage_path character varying(500) NOT NULL,
    status character varying(50) NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    completed_at timestamp with time zone
);


ALTER TABLE public.report_exports OWNER TO postgres;

--
-- Name: screenshots; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.screenshots (
    id uuid NOT NULL,
    device_id uuid NOT NULL,
    user_identity character varying(255) NOT NULL,
    captured_at timestamp with time zone NOT NULL,
    storage_path character varying(500) NOT NULL,
    file_size_bytes integer NOT NULL,
    trigger_type character varying(50) NOT NULL,
    blur_level integer NOT NULL
);


ALTER TABLE public.screenshots OWNER TO postgres;

--
-- Name: sessions; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.sessions (
    id uuid NOT NULL,
    user_id uuid NOT NULL,
    ip_address character varying(45),
    user_agent character varying(500),
    login_time timestamp with time zone DEFAULT now() NOT NULL,
    logout_time timestamp with time zone
);


ALTER TABLE public.sessions OWNER TO postgres;

--
-- Name: teams; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.teams (
    id uuid NOT NULL,
    department_id uuid,
    name character varying(255) NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    organization_id uuid,
    policy_id uuid
);


ALTER TABLE public.teams OWNER TO postgres;

--
-- Name: users; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.users (
    id uuid NOT NULL,
    organization_id uuid NOT NULL,
    team_id uuid,
    email character varying(255) NOT NULL,
    password_hash character varying(255) NOT NULL,
    first_name character varying(100) NOT NULL,
    last_name character varying(100) NOT NULL,
    role character varying(50) NOT NULL,
    is_active boolean NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    custom_role_id uuid
);


ALTER TABLE public.users OWNER TO postgres;

--
-- Name: application_logs id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.application_logs ALTER COLUMN id SET DEFAULT nextval('public.application_logs_id_seq'::regclass);


--
-- Name: audit_logs id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.audit_logs ALTER COLUMN id SET DEFAULT nextval('public.audit_logs_id_seq'::regclass);


--
-- Name: browser_logs id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.browser_logs ALTER COLUMN id SET DEFAULT nextval('public.browser_logs_id_seq'::regclass);


--
-- Name: heartbeats id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.heartbeats ALTER COLUMN id SET DEFAULT nextval('public.heartbeats_id_seq'::regclass);


--
-- Name: idle_logs id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.idle_logs ALTER COLUMN id SET DEFAULT nextval('public.idle_logs_id_seq'::regclass);


--
-- Data for Name: alembic_version; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.alembic_version (version_num) FROM stdin;
83ef0af41132
\.


--
-- Data for Name: alerts; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.alerts (id, device_id, alert_type, severity, title, description, is_resolved, resolved_at, created_at) FROM stdin;
6e664dd1-da47-44da-b862-d2a4ea6d1c57	acdec274-0041-4d9c-a441-23aa65f6f558	Excessive Idle Time	Medium	Excessive Idle Detected	User Prasanth was idle for 228 minutes.	t	2026-08-06 10:02:02.339084+05:30	2026-08-06 10:00:52.259166+05:30
81c14f74-416c-4dce-9e66-d08c6dfcb194	acdec274-0041-4d9c-a441-23aa65f6f558	Excessive Idle Time	Medium	Excessive Idle Detected	User Prasanth was idle for 228 minutes.	t	2026-08-06 12:56:15.854469+05:30	2026-08-06 10:00:52.259166+05:30
57873fa5-3ac0-49e3-92fc-7d9b8c86a286	dd566c5a-0c9a-427b-9095-f35b8c101834	Excessive Idle Time	Medium	Excessive Idle Detected	User Prasanth was idle for 73 minutes.	t	2026-08-06 17:44:21.607334+05:30	2026-08-06 17:42:54.122843+05:30
eeb292ef-0e1f-4e1e-95ae-3aaadfdabc73	acdec274-0041-4d9c-a441-23aa65f6f558	Offline Device	High	Device Went Offline	No heartbeat received since 2026-08-06 10:41:26.628976+05:30.	t	2026-08-07 10:27:46.91717+05:30	2026-08-07 10:26:26.089137+05:30
d3fbf007-7db7-4e54-a7a1-67856a6e74f2	dd566c5a-0c9a-427b-9095-f35b8c101834	Offline Device	High	Device Went Offline	No heartbeat received since 2026-08-06 19:48:11.558173+05:30.	t	2026-08-07 10:27:47.420972+05:30	2026-08-07 10:26:26.089137+05:30
73efd966-e263-4593-91ca-9d50e47c5eca	f48c33d7-1444-4790-bb55-d7c3f93ce4af	Offline Device	High	Device Went Offline	No heartbeat received since 2026-08-07 10:30:31.273769+05:30.	t	2026-08-12 11:54:50.556245+05:30	2026-08-07 10:36:25.828809+05:30
3d5f5243-9528-4edf-a57d-da267971a46b	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Unauthorized Software	High	Unauthorized App Used: msedge.exe	User Administrator ran unauthorized program: C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	t	2026-11-19 14:40:13.064839+05:30	2026-11-19 13:55:42.453439+05:30
46bc11f6-1e52-4bbb-a0fe-818753eebec1	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Unauthorized Software	High	Unauthorized App Used: msedge.exe	User Administrator ran unauthorized program: C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	t	2026-11-19 14:40:13.064808+05:30	2026-11-19 13:55:42.453439+05:30
4af125e2-a893-4def-82f4-9cf96a48b3e4	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Unauthorized Software	High	Unauthorized App Used: msedge.exe	User Administrator ran unauthorized program: C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	t	2026-11-19 14:40:13.064871+05:30	2026-11-19 13:56:42.341021+05:30
532e3c58-2a24-418e-8f92-b0b1a2d809ce	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Unauthorized Software	High	Unauthorized App Used: msedge.exe	User Administrator ran unauthorized program: C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	t	2026-11-19 14:40:13.064863+05:30	2026-11-19 13:56:42.341021+05:30
553f4e4c-2431-4153-ba1b-d99a6436fddf	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Unauthorized Software	High	Unauthorized App Used: msedge.exe	User Administrator ran unauthorized program: C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	t	2026-11-19 14:40:13.064855+05:30	2026-11-19 13:56:42.341021+05:30
8216547f-fb3f-49c5-acb6-d670dba50399	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Unauthorized Software	High	Unauthorized App Used: msedge.exe	User Administrator ran unauthorized program: C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	t	2026-11-19 14:40:13.064847+05:30	2026-11-19 13:56:42.341021+05:30
c866642a-310d-4b5c-99f6-d71b0fa83a38	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Unauthorized Software	High	Unauthorized App Used: msedge.exe	User Administrator ran unauthorized program: C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	t	2026-11-19 14:40:13.06482+05:30	2026-11-19 13:55:42.453439+05:30
d2915213-8909-4dea-bede-483e3dc2a46d	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Excessive Idle Time	Medium	Excessive Idle Detected	User Administrator was idle for 69 minutes.	t	2026-11-19 14:40:13.064779+05:30	2026-11-19 13:55:42.374065+05:30
ea402005-4e1a-4d3e-8b70-300f11f8e91b	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Unauthorized Software	High	Unauthorized App Used: msedge.exe	User Administrator ran unauthorized program: C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	t	2026-11-19 14:40:13.064829+05:30	2026-11-19 13:55:42.453439+05:30
fbc50f2e-c172-484c-97cc-f4a6d989239d	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Unauthorized Software	High	Unauthorized App Used: msedge.exe	User Administrator ran unauthorized program: C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	t	2026-11-19 14:40:13.064879+05:30	2026-11-19 13:56:42.341021+05:30
96f3bbf9-64f6-4dde-85c8-7cc8d105999e	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Excessive Idle Time	Medium	Excessive Idle Detected	User Administrator was idle for 1170 minutes.	t	2026-11-25 10:44:29.919207+05:30	2026-11-25 10:37:16.04507+05:30
5e614241-21be-4b8e-ac97-d754068294fb	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Excessive Idle Time	Medium	Excessive Idle Detected	User Administrator was idle for 4289 minutes.	t	2026-11-25 10:44:36.477459+05:30	2026-11-25 10:37:16.04507+05:30
483610a0-3054-47bf-aa3e-01fc8a582c48	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Excessive Idle Time	Medium	Excessive Idle Detected	User Administrator was idle for 84 minutes.	f	\N	2026-11-25 14:11:44.483006+05:30
\.


--
-- Data for Name: application_logs; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.application_logs (id, device_id, user_identity, app_name, window_title, executable_path, start_time, end_time, duration_seconds, productivity_status, category) FROM stdin;
1	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	LockApp.exe	Windows Default Lock Screen	C:\\Windows\\SystemApps\\Microsoft.LockApp_cw5n1h2txyewy\\LockApp.exe	2026-08-05 17:26:53.320589+05:30	2026-08-05 17:27:39.323082+05:30	46	Neutral	Uncategorized
2	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	LockApp.exe	Windows Default Lock Screen	C:\\Windows\\SystemApps\\Microsoft.LockApp_cw5n1h2txyewy\\LockApp.exe	2026-08-05 17:27:03.646407+05:30	2026-08-05 17:27:39.647143+05:30	36	Neutral	Uncategorized
3	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	explorer.exe	Task Switching	C:\\Windows\\explorer.exe	2026-08-05 17:27:44.647763+05:30	2026-08-05 17:27:46.653779+05:30	2	Neutral	Uncategorized
4	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	explorer.exe	Task Switching	C:\\Windows\\explorer.exe	2026-08-05 17:27:44.328009+05:30	2026-08-05 17:27:48.320054+05:30	3	Neutral	Uncategorized
5	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	WindowsTerminal.exe	C:\\Users\\Prasanth\\Downloads\\agent\\emp-agent (1).exe	C:\\Program Files\\WindowsApps\\Microsoft.WindowsTerminal_1.24.11911.0_x64__8wekyb3d8bbwe\\WindowsTerminal.exe	2026-08-05 17:27:48.320054+05:30	2026-08-05 17:27:58.320091+05:30	10	Neutral	Uncategorized
6	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	WindowsTerminal.exe	C:\\Users\\Prasanth\\Downloads\\agent\\emp-agent (1).exe	C:\\Program Files\\WindowsApps\\Microsoft.WindowsTerminal_1.24.11911.0_x64__8wekyb3d8bbwe\\WindowsTerminal.exe	2026-08-05 17:27:48.647239+05:30	2026-08-05 17:27:58.655993+05:30	10	Neutral	Uncategorized
7	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	explorer.exe	agent - File Explorer	C:\\Windows\\explorer.exe	2026-08-05 17:27:58.655993+05:30	2026-08-05 17:28:03.647633+05:30	4	Neutral	Uncategorized
8	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	explorer.exe	agent - File Explorer	C:\\Windows\\explorer.exe	2026-08-05 17:27:58.320091+05:30	2026-08-05 17:28:04.331631+05:30	6	Neutral	Uncategorized
9	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	explorer.exe	Downloads - File Explorer	C:\\Windows\\explorer.exe	2026-08-05 17:28:03.647633+05:30	2026-08-05 17:28:10.647448+05:30	6	Neutral	Uncategorized
10	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	explorer.exe	Downloads - File Explorer	C:\\Windows\\explorer.exe	2026-08-05 17:28:04.331631+05:30	2026-08-05 17:28:11.340518+05:30	7	Neutral	Uncategorized
11	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	explorer.exe	File In Use	C:\\Windows\\explorer.exe	2026-08-05 17:28:10.647448+05:30	2026-08-05 17:28:11.659+05:30	1	Neutral	Uncategorized
12	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	explorer.exe	Compressing...	C:\\Windows\\explorer.exe	2026-08-05 17:28:11.340518+05:30	2026-08-05 17:28:24.330181+05:30	12	Neutral	Uncategorized
13	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	explorer.exe	Compressing...	C:\\Windows\\explorer.exe	2026-08-05 17:28:11.659+05:30	2026-08-05 17:28:24.656598+05:30	12	Neutral	Uncategorized
14	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	explorer.exe	Processing 	C:\\Windows\\explorer.exe	2026-08-05 17:28:24.330181+05:30	2026-08-05 17:28:33.328147+05:30	8	Neutral	Uncategorized
15	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	explorer.exe	Processing 	C:\\Windows\\explorer.exe	2026-08-05 17:28:24.656598+05:30	2026-08-05 17:28:33.656346+05:30	8	Neutral	Uncategorized
16	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	explorer.exe	Downloads - File Explorer	C:\\Windows\\explorer.exe	2026-08-05 17:28:33.656346+05:30	2026-08-05 17:28:38.714221+05:30	5	Neutral	Uncategorized
17	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	explorer.exe	Downloads - File Explorer	C:\\Windows\\explorer.exe	2026-08-05 17:28:33.328147+05:30	2026-08-05 17:28:39.330306+05:30	6	Neutral	Uncategorized
18	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	WindowsTerminal.exe	C:\\Users\\Prasanth\\Downloads\\agent\\emp-agent (1).exe	C:\\Program Files\\WindowsApps\\Microsoft.WindowsTerminal_1.24.11911.0_x64__8wekyb3d8bbwe\\WindowsTerminal.exe	2026-08-05 17:28:40.329488+05:30	2026-08-05 17:28:42.32695+05:30	1	Neutral	Uncategorized
19	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	WindowsTerminal.exe	C:\\Users\\Prasanth\\Downloads\\agent\\emp-agent (1).exe	C:\\Program Files\\WindowsApps\\Microsoft.WindowsTerminal_1.24.11911.0_x64__8wekyb3d8bbwe\\WindowsTerminal.exe	2026-08-05 17:28:39.647281+05:30	2026-08-05 17:28:42.645485+05:30	2	Neutral	Uncategorized
20	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	explorer.exe	Task Switching	C:\\Windows\\explorer.exe	2026-08-05 17:28:42.32695+05:30	2026-08-05 17:28:44.327452+05:30	2	Neutral	Uncategorized
21	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	explorer.exe	Task Switching	C:\\Windows\\explorer.exe	2026-08-05 17:28:42.645485+05:30	2026-08-05 17:28:44.652343+05:30	2	Neutral	Uncategorized
22	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	OUTLOOK.EXE	Inbox - cloudsupport3@amvionlabs.com - Outlook	C:\\Program Files\\Microsoft Office\\root\\Office16\\OUTLOOK.EXE	2026-08-05 17:28:44.327452+05:30	2026-08-05 17:35:35.326044+05:30	410	Neutral	Uncategorized
23	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	OUTLOOK.EXE	Inbox - cloudsupport3@amvionlabs.com - Outlook	C:\\Program Files\\Microsoft Office\\root\\Office16\\OUTLOOK.EXE	2026-08-05 17:28:44.652343+05:30	2026-08-05 17:35:35.658277+05:30	411	Neutral	Uncategorized
24	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	explorer.exe	Unknown Window	C:\\Windows\\explorer.exe	2026-08-05 17:35:35.326044+05:30	2026-08-05 17:35:37.325805+05:30	1	Neutral	Uncategorized
25	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	explorer.exe	Unknown Window	C:\\Windows\\explorer.exe	2026-08-05 17:35:35.658277+05:30	2026-08-05 17:35:37.658307+05:30	2	Neutral	Uncategorized
26	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	WindowsTerminal.exe	C:\\Users\\Prasanth\\Downloads\\agent\\emp-agent (1).exe	C:\\Program Files\\WindowsApps\\Microsoft.WindowsTerminal_1.24.11911.0_x64__8wekyb3d8bbwe\\WindowsTerminal.exe	2026-08-05 17:35:37.325805+05:30	2026-08-05 17:36:28.329921+05:30	51	Neutral	Uncategorized
27	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	WindowsTerminal.exe	C:\\Users\\Prasanth\\Downloads\\agent\\emp-agent (1).exe	C:\\Program Files\\WindowsApps\\Microsoft.WindowsTerminal_1.24.11911.0_x64__8wekyb3d8bbwe\\WindowsTerminal.exe	2026-08-05 17:35:37.658307+05:30	2026-08-05 17:36:28.652821+05:30	50	Neutral	Uncategorized
28	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	OUTLOOK.EXE	Inbox - cloudsupport3@amvionlabs.com - Outlook	C:\\Program Files\\Microsoft Office\\root\\Office16\\OUTLOOK.EXE	2026-08-05 17:36:28.329921+05:30	2026-08-05 17:36:30.329841+05:30	1	Neutral	Uncategorized
29	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	OUTLOOK.EXE	Inbox - cloudsupport3@amvionlabs.com - Outlook	C:\\Program Files\\Microsoft Office\\root\\Office16\\OUTLOOK.EXE	2026-08-05 17:36:28.652821+05:30	2026-08-05 17:36:30.64833+05:30	1	Neutral	Uncategorized
30	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	LockApp.exe	Windows Default Lock Screen	C:\\Windows\\SystemApps\\Microsoft.LockApp_cw5n1h2txyewy\\LockApp.exe	2026-08-05 17:36:31.657261+05:30	2026-08-05 17:37:08.685614+05:30	37	Neutral	Uncategorized
31	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	LockApp.exe	Windows Default Lock Screen	C:\\Windows\\SystemApps\\Microsoft.LockApp_cw5n1h2txyewy\\LockApp.exe	2026-08-05 17:36:31.324148+05:30	2026-08-05 17:37:09.322836+05:30	37	Neutral	Uncategorized
32	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	OUTLOOK.EXE	Inbox - cloudsupport3@amvionlabs.com - Outlook	C:\\Program Files\\Microsoft Office\\root\\Office16\\OUTLOOK.EXE	2026-08-05 17:37:12.652583+05:30	2026-08-05 17:38:11.649065+05:30	58	Neutral	Uncategorized
33	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	OUTLOOK.EXE	Inbox - cloudsupport3@amvionlabs.com - Outlook	C:\\Program Files\\Microsoft Office\\root\\Office16\\OUTLOOK.EXE	2026-08-05 17:37:13.320323+05:30	2026-08-05 17:38:12.320944+05:30	59	Neutral	Uncategorized
34	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	explorer.exe	Unknown Window	C:\\Windows\\explorer.exe	2026-08-05 17:38:12.320944+05:30	2026-08-05 17:38:13.325417+05:30	1	Neutral	Uncategorized
35	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	explorer.exe	Unknown Window	C:\\Windows\\explorer.exe	2026-08-05 17:38:11.649065+05:30	2026-08-05 17:38:13.645547+05:30	1	Neutral	Uncategorized
36	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	chrome.exe	Inbox (161) - rohan021218@gmail.com - Gmail - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-05 17:38:13.645547+05:30	2026-08-05 17:38:14.655923+05:30	1	Neutral	Uncategorized
37	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	chrome.exe	Inbox (161) - rohan021218@gmail.com - Gmail - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-05 17:38:13.325417+05:30	2026-08-05 17:38:15.333744+05:30	2	Neutral	Uncategorized
38	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	chrome.exe	New Tab - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-05 17:38:15.333744+05:30	2026-08-05 17:38:30.331411+05:30	14	Neutral	Uncategorized
39	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	chrome.exe	New Tab - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-05 17:38:14.655923+05:30	2026-08-05 17:38:30.647743+05:30	15	Neutral	Uncategorized
40	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	chrome.exe	mettupalayam to masinagudi distance - Google Search - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-05 17:38:30.331411+05:30	2026-08-05 17:40:34.32136+05:30	123	Neutral	Uncategorized
41	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	chrome.exe	mettupalayam to masinagudi distance - Google Search - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-05 17:38:30.647743+05:30	2026-08-05 17:40:34.656071+05:30	124	Neutral	Uncategorized
42	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	chrome.exe	Google One - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-05 17:40:34.32136+05:30	2026-08-05 17:40:37.321914+05:30	3	Neutral	Uncategorized
43	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	chrome.exe	Google One - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-05 17:40:34.656071+05:30	2026-08-05 17:40:37.654324+05:30	2	Neutral	Uncategorized
44	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	chrome.exe	Gee Gee Kay - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-05 17:40:37.321914+05:30	2026-08-05 17:40:40.326176+05:30	3	Neutral	Uncategorized
45	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	chrome.exe	Gee Gee Kay - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-05 17:40:37.654324+05:30	2026-08-05 17:40:40.658476+05:30	3	Neutral	Uncategorized
46	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	chrome.exe	Gee Gee Kay - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-05 17:40:41.325245+05:30	2026-08-05 17:41:33.32505+05:30	51	Neutral	Uncategorized
47	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	chrome.exe	Gee Gee Kay - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-05 17:40:41.646069+05:30	2026-08-05 17:41:33.646889+05:30	52	Neutral	Uncategorized
48	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	chrome.exe	mettupalayam to masinagudi distance - Google Search - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-05 17:41:33.32505+05:30	2026-08-05 17:43:16.319917+05:30	102	Neutral	Uncategorized
49	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	chrome.exe	mettupalayam to masinagudi distance - Google Search - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-05 17:41:33.646889+05:30	2026-08-05 17:43:16.66074+05:30	103	Neutral	Uncategorized
50	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	chrome.exe	Pricing Calculator | Microsoft Azure - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-05 17:43:16.319917+05:30	2026-08-05 17:43:17.328428+05:30	1	Neutral	Uncategorized
51	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	chrome.exe	Microsoft Azure - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-05 17:43:17.658097+05:30	2026-08-05 17:43:18.660897+05:30	1	Neutral	Uncategorized
52	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	chrome.exe	az vm | Microsoft Learn - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-05 17:43:18.323958+05:30	2026-08-05 17:43:20.326817+05:30	2	Neutral	Uncategorized
53	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	chrome.exe	az vm | Microsoft Learn - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-05 17:43:18.660897+05:30	2026-08-05 17:43:20.659122+05:30	1	Neutral	Uncategorized
54	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	chrome.exe	Google One - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-05 17:43:20.659122+05:30	2026-08-05 17:43:23.64565+05:30	2	Neutral	Uncategorized
55	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	chrome.exe	Google One - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-05 17:43:20.326817+05:30	2026-08-05 17:43:24.334259+05:30	4	Neutral	Uncategorized
56	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	chrome.exe	Claiming Health Insurance - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-05 17:43:24.334259+05:30	2026-08-05 17:43:26.3344+05:30	2	Neutral	Uncategorized
57	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	chrome.exe	Claiming Health Insurance - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-05 17:43:23.64565+05:30	2026-08-05 17:43:26.66029+05:30	3	Neutral	Uncategorized
58	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	chrome.exe	amvionlabs - Google Search - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-05 17:43:26.3344+05:30	2026-08-05 17:43:29.333725+05:30	2	Neutral	Uncategorized
59	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	chrome.exe	amvionlabs - Google Search - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-05 17:43:26.66029+05:30	2026-08-05 17:43:29.650158+05:30	2	Neutral	Uncategorized
60	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	chrome.exe	Gee Gee Kay - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-05 17:43:29.333725+05:30	2026-08-05 17:45:35.327752+05:30	125	Neutral	Uncategorized
61	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	chrome.exe	Gee Gee Kay - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-05 17:43:29.650158+05:30	2026-08-05 17:45:35.649472+05:30	125	Neutral	Uncategorized
62	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	chrome.exe	Pricing Calculator | Microsoft Azure - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-05 17:45:35.327752+05:30	2026-08-05 17:45:39.328933+05:30	4	Neutral	Uncategorized
63	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	chrome.exe	Pricing Calculator | Microsoft Azure - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-05 17:45:35.649472+05:30	2026-08-05 17:45:39.648417+05:30	3	Neutral	Uncategorized
64	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	chrome.exe	Compute infrastructure - Microsoft Azure - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-05 17:45:39.328933+05:30	2026-08-05 17:45:41.327331+05:30	1	Neutral	Uncategorized
65	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	chrome.exe	Compute infrastructure - Microsoft Azure - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-05 17:45:39.648417+05:30	2026-08-05 17:45:41.661084+05:30	2	Neutral	Uncategorized
66	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	chrome.exe	Pricing Calculator | Microsoft Azure - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-05 17:45:41.327331+05:30	2026-08-05 17:47:53.320562+05:30	131	Neutral	Uncategorized
67	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	chrome.exe	Pricing Calculator | Microsoft Azure - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-05 17:45:41.661084+05:30	2026-08-05 17:47:53.648706+05:30	131	Neutral	Uncategorized
68	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	chrome.exe	Claiming Health Insurance - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-05 17:47:53.320562+05:30	2026-08-05 17:47:54.320903+05:30	1	Neutral	Uncategorized
69	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	chrome.exe	Claiming Health Insurance - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-05 17:47:53.648706+05:30	2026-08-05 17:47:54.653591+05:30	1	Neutral	Uncategorized
70	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	chrome.exe	Google One - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-05 17:47:54.320903+05:30	2026-08-05 17:47:55.325042+05:30	1	Neutral	Uncategorized
71	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	chrome.exe	Google One - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-05 17:47:54.653591+05:30	2026-08-05 17:47:55.654146+05:30	1	Neutral	Uncategorized
72	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	chrome.exe	Inbox (161) - rohan021218@gmail.com - Gmail - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-05 17:47:55.325042+05:30	2026-08-05 17:49:44.334554+05:30	109	Neutral	Uncategorized
73	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	chrome.exe	Inbox (161) - rohan021218@gmail.com - Gmail - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-05 17:47:55.654146+05:30	2026-08-05 17:49:44.649308+05:30	108	Neutral	Uncategorized
74	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	explorer.exe	Unknown Window	C:\\Windows\\explorer.exe	2026-08-05 17:49:44.649308+05:30	2026-08-05 17:49:45.651399+05:30	1	Neutral	Uncategorized
75	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	explorer.exe	Unknown Window	C:\\Windows\\explorer.exe	2026-08-05 17:49:44.334554+05:30	2026-08-05 17:49:46.331858+05:30	1	Neutral	Uncategorized
76	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	brave.exe	rac 98 ticket status its conform beath seat i irctc - Brave Search - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-05 17:49:45.651399+05:30	2026-08-05 17:50:03.659246+05:30	18	Neutral	Uncategorized
77	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	brave.exe	rac 98 ticket status its conform beath seat i irctc - Brave Search - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-05 17:49:46.331858+05:30	2026-08-05 17:50:04.324351+05:30	17	Neutral	Uncategorized
78	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	brave.exe	Welcome to Indian Railway Passenger Reservation Enquiry - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-05 17:50:03.659246+05:30	2026-08-05 17:51:12.645641+05:30	68	Neutral	Uncategorized
79	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	brave.exe	Welcome to Indian Railway Passenger Reservation Enquiry - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-05 17:50:04.324351+05:30	2026-08-05 17:51:13.334449+05:30	69	Neutral	Uncategorized
80	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	brave.exe	New Private Tab - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-05 17:51:13.334449+05:30	2026-08-05 17:52:09.324971+05:30	55	Neutral	Uncategorized
81	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	brave.exe	New Private Tab - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-05 17:51:12.645641+05:30	2026-08-05 17:52:09.649434+05:30	57	Neutral	Uncategorized
82	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	SearchHost.exe	Search	C:\\Windows\\SystemApps\\MicrosoftWindows.Client.CBS_cw5n1h2txyewy\\SearchHost.exe	2026-08-05 17:52:09.324971+05:30	2026-08-05 17:52:10.363463+05:30	1	Neutral	Uncategorized
83	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	SearchHost.exe	Search	C:\\Windows\\SystemApps\\MicrosoftWindows.Client.CBS_cw5n1h2txyewy\\SearchHost.exe	2026-08-05 17:52:09.649434+05:30	2026-08-05 17:52:10.674943+05:30	1	Neutral	Uncategorized
84	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	LockApp.exe	Windows Default Lock Screen	C:\\Windows\\SystemApps\\Microsoft.LockApp_cw5n1h2txyewy\\LockApp.exe	2026-08-05 17:52:12.66147+05:30	2026-08-05 17:57:10.64536+05:30	297	Neutral	Uncategorized
85	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	LockApp.exe	Windows Default Lock Screen	C:\\Windows\\SystemApps\\Microsoft.LockApp_cw5n1h2txyewy\\LockApp.exe	2026-08-05 17:52:12.351204+05:30	2026-08-05 17:57:11.325302+05:30	298	Neutral	Uncategorized
86	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	LockApp.exe	Windows Default Lock Screen	C:\\Windows\\SystemApps\\Microsoft.LockApp_cw5n1h2txyewy\\LockApp.exe	2026-08-05 17:59:08.322125+05:30	2026-08-05 17:59:11.331828+05:30	3	Neutral	Uncategorized
87	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	LockApp.exe	Windows Default Lock Screen	C:\\Windows\\SystemApps\\Microsoft.LockApp_cw5n1h2txyewy\\LockApp.exe	2026-08-05 17:59:08.652021+05:30	2026-08-05 17:59:11.64953+05:30	2	Neutral	Uncategorized
88	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	explorer.exe	UnlockingWindow	C:\\Windows\\explorer.exe	2026-08-05 17:59:19.342133+05:30	2026-08-05 17:59:21.337905+05:30	1	Neutral	Uncategorized
89	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	explorer.exe	UnlockingWindow	C:\\Windows\\explorer.exe	2026-08-05 17:59:19.656484+05:30	2026-08-05 17:59:21.657024+05:30	2	Neutral	Uncategorized
90	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	brave.exe	New Private Tab - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-05 17:59:22.31972+05:30	2026-08-05 17:59:23.32555+05:30	1	Neutral	Uncategorized
91	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	chrome.exe	Inbox (161) - rohan021218@gmail.com - Gmail - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-05 17:59:23.32555+05:30	2026-08-05 17:59:24.35267+05:30	1	Neutral	Uncategorized
92	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	OUTLOOK.EXE	Inbox - cloudsupport3@amvionlabs.com - Outlook	C:\\Program Files\\Microsoft Office\\root\\Office16\\OUTLOOK.EXE	2026-08-05 17:59:23.648758+05:30	2026-08-05 17:59:24.653133+05:30	1	Neutral	Uncategorized
93	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	explorer.exe	Unknown Window	C:\\Windows\\explorer.exe	2026-08-05 17:59:24.653133+05:30	2026-08-05 17:59:26.65113+05:30	1	Neutral	Uncategorized
94	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	ApplicationFrameHost.exe	Calculator	C:\\Windows\\System32\\ApplicationFrameHost.exe	2026-08-05 17:59:26.65113+05:30	2026-08-05 17:59:27.65227+05:30	1	Neutral	Uncategorized
95	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	explorer.exe	Unknown Window	C:\\Windows\\explorer.exe	2026-08-05 17:59:24.35267+05:30	2026-08-05 17:59:28.322308+05:30	3	Neutral	Uncategorized
96	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	explorer.exe	Unknown Window	C:\\Windows\\explorer.exe	2026-08-05 17:59:27.65227+05:30	2026-08-05 17:59:28.699463+05:30	1	Neutral	Uncategorized
99	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	explorer.exe	Unknown Window	C:\\Windows\\explorer.exe	2026-08-05 18:02:53.318815+05:30	2026-08-05 18:02:57.32975+05:30	4	Neutral	Uncategorized
100	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	explorer.exe	Unknown Window	C:\\Windows\\explorer.exe	2026-08-05 18:02:53.651493+05:30	2026-08-05 18:02:57.675418+05:30	4	Neutral	Uncategorized
101	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	LockApp.exe	Windows Default Lock Screen	C:\\Windows\\SystemApps\\Microsoft.LockApp_cw5n1h2txyewy\\LockApp.exe	2026-08-05 18:02:58.333325+05:30	2026-08-05 18:03:02.318529+05:30	3	Neutral	Uncategorized
102	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	LockApp.exe	Windows Default Lock Screen	C:\\Windows\\SystemApps\\Microsoft.LockApp_cw5n1h2txyewy\\LockApp.exe	2026-08-05 18:02:58.646334+05:30	2026-08-05 18:03:02.660222+05:30	4	Neutral	Uncategorized
97	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	LockApp.exe	Windows Default Lock Screen	C:\\Windows\\SystemApps\\Microsoft.LockApp_cw5n1h2txyewy\\LockApp.exe	2026-08-05 17:59:29.648214+05:30	2026-08-05 18:02:48.671496+05:30	199	Neutral	Uncategorized
98	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	LockApp.exe	Windows Default Lock Screen	C:\\Windows\\SystemApps\\Microsoft.LockApp_cw5n1h2txyewy\\LockApp.exe	2026-08-05 17:59:29.319939+05:30	2026-08-05 18:02:49.322919+05:30	200	Neutral	Uncategorized
103	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	LockApp.exe	Windows Default Lock Screen	C:\\Windows\\SystemApps\\Microsoft.LockApp_cw5n1h2txyewy\\LockApp.exe	2026-08-05 18:03:33.32421+05:30	2026-08-05 18:12:56.322275+05:30	562	Neutral	Uncategorized
104	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	LockApp.exe	Windows Default Lock Screen	C:\\Windows\\SystemApps\\Microsoft.LockApp_cw5n1h2txyewy\\LockApp.exe	2026-08-05 18:03:33.646666+05:30	2026-08-05 18:12:56.650646+05:30	563	Neutral	Uncategorized
105	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	LockApp.exe	Windows Default Lock Screen	C:\\Windows\\SystemApps\\Microsoft.LockApp_cw5n1h2txyewy\\LockApp.exe	2026-08-05 21:56:00.216806+05:30	2026-08-05 21:56:02.221961+05:30	2	Neutral	Uncategorized
106	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	LockApp.exe	Windows Default Lock Screen	C:\\Windows\\SystemApps\\Microsoft.LockApp_cw5n1h2txyewy\\LockApp.exe	2026-08-05 21:56:00.539215+05:30	2026-08-05 21:56:02.552754+05:30	2	Neutral	Uncategorized
107	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	explorer.exe	Unknown Window	C:\\Windows\\explorer.exe	2026-08-05 21:56:08.219274+05:30	2026-08-05 21:56:47.227537+05:30	39	Neutral	Uncategorized
108	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	explorer.exe	Unknown Window	C:\\Windows\\explorer.exe	2026-08-05 21:56:08.544762+05:30	2026-08-05 21:56:47.542982+05:30	38	Neutral	Uncategorized
109	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	OUTLOOK.EXE	Inbox - cloudsupport3@amvionlabs.com - Outlook	C:\\Program Files\\Microsoft Office\\root\\Office16\\OUTLOOK.EXE	2026-08-05 21:56:47.542982+05:30	2026-08-05 21:56:52.548052+05:30	5	Neutral	Uncategorized
110	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	OUTLOOK.EXE	Inbox - cloudsupport3@amvionlabs.com - Outlook	C:\\Program Files\\Microsoft Office\\root\\Office16\\OUTLOOK.EXE	2026-08-05 21:56:47.227537+05:30	2026-08-05 21:56:53.214317+05:30	5	Neutral	Uncategorized
111	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	WindowsTerminal.exe	C:\\Users\\Prasanth\\Downloads\\agent\\emp-agent (1).exe	C:\\Program Files\\WindowsApps\\Microsoft.WindowsTerminal_1.24.11911.0_x64__8wekyb3d8bbwe\\WindowsTerminal.exe	2026-08-06 10:00:52.749016+05:30	2026-08-06 10:00:58.755541+05:30	6	Neutral	Uncategorized
112	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	explorer.exe	agent - File Explorer	C:\\Windows\\explorer.exe	2026-08-06 10:00:58.755541+05:30	2026-08-06 10:05:43.781494+05:30	285	Neutral	Uncategorized
113	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	brave.exe	Welcome to Indian Railway Passenger Reservation Enquiry - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 10:05:43.781494+05:30	2026-08-06 10:06:07.767364+05:30	23	Neutral	Uncategorized
114	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	brave.exe	pnr status - Brave Search - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 10:06:07.767364+05:30	2026-08-06 10:06:10.778365+05:30	3	Neutral	Uncategorized
115	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	brave.exe	Welcome to Indian Railway Passenger Reservation Enquiry - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 10:06:10.778365+05:30	2026-08-06 10:06:26.791973+05:30	16	Neutral	Uncategorized
116	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	brave.exe	pnr status - Brave Search - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 10:06:26.791973+05:30	2026-08-06 10:06:28.773683+05:30	1	Neutral	Uncategorized
117	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	brave.exe	Welcome to Indian Railway Passenger Reservation Enquiry - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 10:06:28.773683+05:30	2026-08-06 10:09:10.776633+05:30	162	Neutral	Uncategorized
118	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	brave.exe	New Private Tab - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 10:09:10.776633+05:30	2026-08-06 10:09:16.786377+05:30	6	Neutral	Uncategorized
119	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	brave.exe	Private New Tab - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 10:09:16.786377+05:30	2026-08-06 10:09:18.785765+05:30	1	Neutral	Uncategorized
120	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	brave.exe	tn tasmac gov in - Brave Search - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 10:09:18.785765+05:30	2026-08-06 10:09:21.794581+05:30	3	Neutral	Uncategorized
121	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	brave.exe	TASMAC - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 10:09:21.794581+05:30	2026-08-06 10:09:26.785599+05:30	4	Neutral	Uncategorized
122	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	brave.exe	tasmac.tn.gov.in is asking you to	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 10:09:26.785599+05:30	2026-08-06 10:09:31.782345+05:30	4	Neutral	Uncategorized
123	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	brave.exe	TASMAC - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 10:09:31.782345+05:30	2026-08-06 10:13:20.794544+05:30	229	Neutral	Uncategorized
124	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	brave.exe	Welcome to Indian Railway Passenger Reservation Enquiry - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 10:13:20.794544+05:30	2026-08-06 10:13:21.801807+05:30	1	Neutral	Uncategorized
125	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	brave.exe	Welcome to Indian Railway Passenger Reservation Enquiry - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 10:13:22.801323+05:30	2026-08-06 10:13:26.788375+05:30	3	Neutral	Uncategorized
126	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	brave.exe	TASMAC - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 10:13:26.788375+05:30	2026-08-06 10:13:33.80058+05:30	7	Neutral	Uncategorized
127	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	brave.exe	IRCTC – Official Indian Railway Catering & Tourism Corporation Portal - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 10:13:34.796772+05:30	2026-08-06 10:13:43.828946+05:30	9	Neutral	Uncategorized
128	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	explorer.exe	Unknown Window	C:\\Windows\\explorer.exe	2026-08-06 10:13:43.828946+05:30	2026-08-06 10:13:45.796988+05:30	1	Neutral	Uncategorized
129	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	OUTLOOK.EXE	Inbox - cloudsupport3@amvionlabs.com - Outlook	C:\\Program Files\\Microsoft Office\\root\\Office16\\OUTLOOK.EXE	2026-08-06 10:13:45.796988+05:30	2026-08-06 10:13:48.795535+05:30	2	Neutral	Uncategorized
130	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	OUTLOOK.EXE	Inbox - cloudsupport3@amvionlabs.com - Outlook	C:\\Program Files\\Microsoft Office\\root\\Office16\\OUTLOOK.EXE	2026-08-06 10:13:49.794931+05:30	2026-08-06 10:14:35.803441+05:30	46	Neutral	Uncategorized
131	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	chrome.exe	(164) WhatsApp - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 10:14:35.803441+05:30	2026-08-06 10:14:37.804963+05:30	2	Neutral	Uncategorized
132	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	chrome.exe	(164) WhatsApp - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 10:14:38.80027+05:30	2026-08-06 10:14:47.794316+05:30	8	Neutral	Uncategorized
133	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	chrome.exe	(163) WhatsApp - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 10:14:47.794316+05:30	2026-08-06 10:15:09.796927+05:30	22	Neutral	Uncategorized
134	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	chrome.exe	New Incognito Tab - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 10:15:09.796927+05:30	2026-08-06 10:15:12.795384+05:30	2	Neutral	Uncategorized
135	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	chrome.exe	(163) WhatsApp - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 10:15:12.795384+05:30	2026-08-06 10:15:14.796544+05:30	2	Neutral	Uncategorized
136	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	explorer.exe	Unknown Window	C:\\Windows\\explorer.exe	2026-08-06 10:15:14.796544+05:30	2026-08-06 10:15:16.792746+05:30	1	Neutral	Uncategorized
137	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	chrome.exe	(163) WhatsApp - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 10:15:16.792746+05:30	2026-08-06 10:15:25.79577+05:30	9	Neutral	Uncategorized
138	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	chrome.exe	New Incognito Tab - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 10:15:25.79577+05:30	2026-08-06 10:15:27.804313+05:30	2	Neutral	Uncategorized
139	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	explorer.exe	Unknown Window	C:\\Windows\\explorer.exe	2026-08-06 10:15:27.804313+05:30	2026-08-06 10:15:29.798022+05:30	1	Neutral	Uncategorized
140	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	brave.exe	IRCTC – Official Indian Railway Catering & Tourism Corporation Portal - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 10:15:29.798022+05:30	2026-08-06 10:15:30.815706+05:30	1	Neutral	Uncategorized
141	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	brave.exe	New Private Tab - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 10:15:30.815706+05:30	2026-08-06 10:15:32.794344+05:30	1	Neutral	Uncategorized
142	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	brave.exe	Private New Tab - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 10:15:32.794344+05:30	2026-08-06 10:15:33.805181+05:30	1	Neutral	Uncategorized
143	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	brave.exe	YouTube - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 10:15:33.805181+05:30	2026-08-06 10:15:34.814178+05:30	1	Neutral	Uncategorized
144	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	ShellExperienceHost.exe	Quick settings	C:\\Windows\\SystemApps\\ShellExperienceHost_cw5n1h2txyewy\\ShellExperienceHost.exe	2026-08-06 10:15:35.7994+05:30	2026-08-06 10:16:34.796938+05:30	58	Neutral	Uncategorized
145	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	brave.exe	YouTube - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 10:16:34.796938+05:30	2026-08-06 10:16:40.800451+05:30	6	Neutral	Uncategorized
146	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	brave.exe	yalae yalae song - YouTube - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 10:16:40.800451+05:30	2026-08-06 10:16:45.80621+05:30	5	Neutral	Uncategorized
147	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	brave.exe	Official : Yaeley Yaeley Maruthu Video Song | Pandiyanaadu | Vishal, Lakshmi Menon - YouTube - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 10:16:46.802626+05:30	2026-08-06 10:16:59.798404+05:30	12	Neutral	Uncategorized
148	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	brave.exe	IRCTC – Official Indian Railway Catering & Tourism Corporation Portal - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 10:16:59.798404+05:30	2026-08-06 10:17:01.810899+05:30	2	Neutral	Uncategorized
149	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	brave.exe	Welcome to Indian Railway Passenger Reservation Enquiry - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 10:17:02.799143+05:30	2026-08-06 10:17:04.797203+05:30	1	Neutral	Uncategorized
150	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	ms-teams.exe	Chat | K, Natarajan | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 10:17:04.797203+05:30	2026-08-06 10:17:11.804711+05:30	7	Neutral	Uncategorized
151	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	chrome.exe	Compute infrastructure - Microsoft Azure - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 10:17:11.804711+05:30	2026-08-06 10:17:13.79783+05:30	1	Neutral	Uncategorized
152	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	chrome.exe	All Mail - rohan021218@gmail.com - Gmail - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 10:17:13.79783+05:30	2026-08-06 10:17:23.817612+05:30	10	Neutral	Uncategorized
598	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	New Tab - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 16:51:46.428192+05:30	2026-08-06 16:51:55.441546+05:30	9	Neutral	Uncategorized
153	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	chrome.exe	Inbox (161) - rohan021218@gmail.com - Gmail - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 10:17:23.817612+05:30	2026-08-06 10:17:28.802223+05:30	4	Neutral	Uncategorized
154	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	chrome.exe	Google One - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 10:17:28.802223+05:30	2026-08-06 10:17:29.81358+05:30	1	Neutral	Uncategorized
155	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	chrome.exe	Claiming Health Insurance - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 10:17:29.81358+05:30	2026-08-06 10:17:32.812211+05:30	2	Neutral	Uncategorized
156	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	chrome.exe	Compute infrastructure - Microsoft Azure - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 10:17:33.803117+05:30	2026-08-06 10:17:34.811226+05:30	1	Neutral	Uncategorized
157	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	chrome.exe	Inbox (161) - rohan021218@gmail.com - Gmail - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 10:17:34.811226+05:30	2026-08-06 10:17:50.80415+05:30	15	Neutral	Uncategorized
158	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	msedge.exe	Crescent University, Top Engineering College, Best Engineering College, Top Engineering College in Tamilnadu, Best Engineering College in Tamilnadu, Top Engineering college in Chennai, Best placement in Chennai, and 2 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-06 10:17:50.80415+05:30	2026-08-06 10:17:52.811327+05:30	2	Neutral	Uncategorized
159	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	msedge.exe	PROD-SITE - Microsoft Azure and 2 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-06 10:17:54.807786+05:30	2026-08-06 10:17:58.085295+05:30	3	Neutral	Uncategorized
160	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	msedge.exe	Microsoft Azure and 2 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-06 10:17:58.085295+05:30	2026-08-06 10:17:59.807148+05:30	1	Neutral	Uncategorized
161	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	msedge.exe	portal.azure.com/auth/login/ and 2 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-06 10:18:00.804636+05:30	2026-08-06 10:18:01.912061+05:30	1	Neutral	Uncategorized
162	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	msedge.exe	Microsoft Azure and 2 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-06 10:18:01.912061+05:30	2026-08-06 10:18:06.800778+05:30	4	Neutral	Uncategorized
163	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	msedge.exe	Crescent University, Top Engineering College, Best Engineering College, Top Engineering College in Tamilnadu, Best Engineering College in Tamilnadu, Top Engineering college in Chennai, Best placement in Chennai, and 2 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-06 10:18:06.800778+05:30	2026-08-06 10:18:09.81781+05:30	3	Neutral	Uncategorized
164	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	msedge.exe	PROD-SITE - Microsoft Azure and 2 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-06 10:18:10.80559+05:30	2026-08-06 10:18:13.806425+05:30	3	Neutral	Uncategorized
165	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	msedge.exe	Compute infrastructure - Microsoft Azure and 2 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-06 10:18:13.806425+05:30	2026-08-06 10:18:25.813804+05:30	12	Neutral	Uncategorized
166	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	msedge.exe	PROD-SITE - Microsoft Azure and 2 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-06 10:18:25.813804+05:30	2026-08-06 10:18:31.818879+05:30	6	Neutral	Uncategorized
167	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	ms-teams.exe	Chat | An Virtual Machine Issue | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 10:18:31.818879+05:30	2026-08-06 10:18:37.814775+05:30	5	Neutral	Uncategorized
168	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	ms-teams.exe	Chat | K, Natarajan | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 10:18:37.814775+05:30	2026-08-06 10:18:45.814749+05:30	7	Neutral	Uncategorized
169	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	msedge.exe	PROD-SITE - Microsoft Azure and 2 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-06 10:18:45.814749+05:30	2026-08-06 10:19:07.8048+05:30	21	Neutral	Uncategorized
170	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	msedge.exe	Service Health - Microsoft Azure and 2 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-06 10:19:07.8048+05:30	2026-08-06 10:19:34.806155+05:30	27	Neutral	Uncategorized
171	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	msedge.exe	Service Health Details - Microsoft Azure and 2 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-06 10:19:34.806155+05:30	2026-08-06 10:19:35.826499+05:30	1	Neutral	Uncategorized
172	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	msedge.exe	We’re changing how Azure Standard HDD managed disk transactions are billed - Microsoft Azure and 2 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-06 10:19:35.826499+05:30	2026-08-06 10:19:53.809235+05:30	17	Neutral	Uncategorized
173	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	msedge.exe	Service Health - Microsoft Azure and 2 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-06 10:19:53.809235+05:30	2026-08-06 10:20:21.817365+05:30	28	Neutral	Uncategorized
174	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	msedge.exe	Compute infrastructure - Microsoft Azure and 2 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-06 10:20:21.817365+05:30	2026-08-06 10:20:22.925288+05:30	1	Neutral	Uncategorized
175	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	explorer.exe	Unknown Window	C:\\Windows\\explorer.exe	2026-08-06 10:20:22.925288+05:30	2026-08-06 10:20:24.092754+05:30	1	Neutral	Uncategorized
176	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	brave.exe	Official : Yaeley Yaeley Maruthu Video Song | Pandiyanaadu | Vishal, Lakshmi Menon - YouTube - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 10:20:24.872326+05:30	2026-08-06 10:20:55.814046+05:30	30	Neutral	Uncategorized
177	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	explorer.exe	Unknown Window	C:\\Windows\\explorer.exe	2026-08-06 10:20:55.814046+05:30	2026-08-06 10:20:56.818316+05:30	1	Neutral	Uncategorized
178	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	chrome.exe	Inbox (161) - rohan021218@gmail.com - Gmail - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 10:20:56.818316+05:30	2026-08-06 10:20:58.821523+05:30	2	Neutral	Uncategorized
179	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	chrome.exe	Claiming Health Insurance - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 10:20:58.821523+05:30	2026-08-06 10:22:06.818643+05:30	67	Neutral	Uncategorized
180	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	explorer.exe	Unknown Window	C:\\Windows\\explorer.exe	2026-08-06 10:22:06.818643+05:30	2026-08-06 10:22:08.844309+05:30	2	Neutral	Uncategorized
181	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	brave.exe	Pattatthu Yaanai - Enna Oru Enna Oru Video | Vishal | SS Thaman - YouTube - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 10:22:08.844309+05:30	2026-08-06 10:22:12.812419+05:30	3	Neutral	Uncategorized
182	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	brave.exe	New Private Tab - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 10:22:12.812419+05:30	2026-08-06 10:22:55.82402+05:30	43	Neutral	Uncategorized
183	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	brave.exe	Private New Tab - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 10:22:55.82402+05:30	2026-08-06 10:22:57.81639+05:30	1	Neutral	Uncategorized
184	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	brave.exe	in tamilnadu train will drinking is allowed or not any section - Brave Search - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 10:22:57.81639+05:30	2026-08-06 10:23:15.829904+05:30	18	Neutral	Uncategorized
185	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	ms-teams.exe	Chat | K, Natarajan | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 10:23:20.820729+05:30	2026-08-06 10:23:26.831875+05:30	6	Neutral	Uncategorized
186	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	gokarna - Google Search - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 12:02:40.410535+05:30	2026-08-06 12:05:17.422676+05:30	157	Neutral	Uncategorized
187	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Pricing Calculator | Microsoft Azure - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 12:08:47.415892+05:30	2026-08-06 12:08:49.421602+05:30	2	Neutral	Uncategorized
188	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Cost calculator - Microsoft Azure - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 12:08:49.421602+05:30	2026-08-06 12:08:51.423099+05:30	2	Neutral	Uncategorized
371	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	explorer.exe	Unknown Window	C:\\Windows\\explorer.exe	2026-08-06 15:18:03.42771+05:30	2026-08-06 15:18:04.644614+05:30	1	Neutral	Uncategorized
189	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | K, Natarajan | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 12:08:51.423099+05:30	2026-08-06 12:08:56.419276+05:30	4	Neutral	Uncategorized
190	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | Performance issues with instances in a particul... - TrackingID#2606020030006361 - [#247053] | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 12:08:56.419276+05:30	2026-08-06 12:08:58.415304+05:30	1	Neutral	Uncategorized
191	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | GBA M365 Health assessment discussion | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 12:08:58.415304+05:30	2026-08-06 12:09:00.413173+05:30	1	Neutral	Uncategorized
192	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	SAMPAT - TMS - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 12:09:00.413173+05:30	2026-08-06 12:14:04.416863+05:30	304	Neutral	Uncategorized
193	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	SAMPAT - TMS - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 12:14:15.421327+05:30	2026-08-06 12:14:16.440249+05:30	1	Neutral	Uncategorized
194	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	explorer.exe	File Explorer	C:\\Windows\\explorer.exe	2026-08-06 12:14:17.420428+05:30	2026-08-06 12:14:18.459784+05:30	1	Neutral	Uncategorized
195	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	explorer.exe	Home - File Explorer	C:\\Windows\\explorer.exe	2026-08-06 12:14:18.459784+05:30	2026-08-06 12:14:23.414221+05:30	4	Neutral	Uncategorized
196	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	explorer.exe	Downloads - File Explorer	C:\\Windows\\explorer.exe	2026-08-06 12:14:23.414221+05:30	2026-08-06 12:14:25.415082+05:30	2	Neutral	Uncategorized
197	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	OpenWith.exe	Unknown Window	C:\\Windows\\System32\\OpenWith.exe	2026-08-06 12:14:25.415082+05:30	2026-08-06 12:14:27.414858+05:30	1	Neutral	Uncategorized
198	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	Notepad.exe	*My assessment - Notepad	C:\\Program Files\\WindowsApps\\Microsoft.WindowsNotepad_11.2606.15.0_x64__8wekyb3d8bbwe\\Notepad\\Notepad.exe	2026-08-06 12:14:27.414858+05:30	2026-08-06 12:14:28.42555+05:30	1	Neutral	Uncategorized
199	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	Notepad.exe	config.json - Notepad	C:\\Program Files\\WindowsApps\\Microsoft.WindowsNotepad_11.2606.15.0_x64__8wekyb3d8bbwe\\Notepad\\Notepad.exe	2026-08-06 12:14:28.42555+05:30	2026-08-06 12:14:30.429508+05:30	2	Neutral	Uncategorized
200	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	Notepad.exe	*My assessment - Notepad	C:\\Program Files\\WindowsApps\\Microsoft.WindowsNotepad_11.2606.15.0_x64__8wekyb3d8bbwe\\Notepad\\Notepad.exe	2026-08-06 12:14:30.429508+05:30	2026-08-06 12:14:31.546336+05:30	1	Neutral	Uncategorized
201	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	explorer.exe	Downloads - File Explorer	C:\\Windows\\explorer.exe	2026-08-06 12:14:31.546336+05:30	2026-08-06 12:15:34.417554+05:30	62	Neutral	Uncategorized
202	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	OUTLOOK.EXE	Inbox - cloudsupport3@amvionlabs.com - Outlook	C:\\Program Files\\Microsoft Office\\root\\Office16\\OUTLOOK.EXE	2026-08-06 12:15:34.417554+05:30	2026-08-06 12:16:03.420107+05:30	29	Neutral	Uncategorized
203	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	SearchHost.exe	Search	C:\\Windows\\SystemApps\\MicrosoftWindows.Client.CBS_cw5n1h2txyewy\\SearchHost.exe	2026-08-06 12:16:05.418928+05:30	2026-08-06 12:16:15.415589+05:30	9	Neutral	Uncategorized
204	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	explorer.exe	Unknown Window	C:\\Windows\\explorer.exe	2026-08-06 12:16:15.415589+05:30	2026-08-06 12:16:16.425183+05:30	1	Neutral	Uncategorized
205	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	WindowsTerminal.exe	Command Prompt	C:\\Program Files\\WindowsApps\\Microsoft.WindowsTerminal_1.24.11911.0_x64__8wekyb3d8bbwe\\WindowsTerminal.exe	2026-08-06 12:16:16.425183+05:30	2026-08-06 12:16:28.419889+05:30	11	Neutral	Uncategorized
207	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	WindowsTerminal.exe	Command Prompt	C:\\Program Files\\WindowsApps\\Microsoft.WindowsTerminal_1.24.11911.0_x64__8wekyb3d8bbwe\\WindowsTerminal.exe	2026-08-06 12:25:34.434934+05:30	2026-08-06 12:25:35.436072+05:30	1	Neutral	Uncategorized
206	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	WindowsTerminal.exe	Command Prompt	C:\\Program Files\\WindowsApps\\Microsoft.WindowsTerminal_1.24.11911.0_x64__8wekyb3d8bbwe\\WindowsTerminal.exe	2026-08-06 12:16:29.41534+05:30	2026-08-06 12:21:54.41902+05:30	325	Neutral	Uncategorized
208	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	LockApp.exe	Windows Default Lock Screen	C:\\Windows\\SystemApps\\Microsoft.LockApp_cw5n1h2txyewy\\LockApp.exe	2026-08-06 12:25:35.436072+05:30	2026-08-06 12:28:40.426749+05:30	184	Neutral	Uncategorized
209	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	WindowsTerminal.exe	Command Prompt	C:\\Program Files\\WindowsApps\\Microsoft.WindowsTerminal_1.24.11911.0_x64__8wekyb3d8bbwe\\WindowsTerminal.exe	2026-08-06 12:28:58.424454+05:30	2026-08-06 12:28:59.640115+05:30	1	Neutral	Uncategorized
210	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	explorer.exe	Unknown Window	C:\\Windows\\explorer.exe	2026-08-06 12:28:59.640115+05:30	2026-08-06 12:29:02.424168+05:30	2	Neutral	Uncategorized
211	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	OUTLOOK.EXE	Inbox - cloudsupport3@amvionlabs.com - Outlook	C:\\Program Files\\Microsoft Office\\root\\Office16\\OUTLOOK.EXE	2026-08-06 12:29:02.424168+05:30	2026-08-06 12:29:04.446786+05:30	2	Neutral	Uncategorized
212	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	LockApp.exe	Windows Default Lock Screen	C:\\Windows\\SystemApps\\Microsoft.LockApp_cw5n1h2txyewy\\LockApp.exe	2026-08-06 12:29:05.420594+05:30	2026-08-06 12:34:04.421699+05:30	299	Neutral	Uncategorized
213	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	OUTLOOK.EXE	Inbox - cloudsupport3@amvionlabs.com - Outlook	C:\\Program Files\\Microsoft Office\\root\\Office16\\OUTLOOK.EXE	2026-08-06 12:55:14.494063+05:30	2026-08-06 12:55:16.422191+05:30	1	Neutral	Uncategorized
214	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	explorer.exe	Unknown Window	C:\\Windows\\explorer.exe	2026-08-06 12:55:16.422191+05:30	2026-08-06 12:55:17.430626+05:30	1	Neutral	Uncategorized
215	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | GBA M365 Health assessment discussion | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 12:55:17.430626+05:30	2026-08-06 12:55:21.121185+05:30	3	Neutral	Uncategorized
216	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | GBA M365 Health assessment discussion | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 12:55:22.142261+05:30	2026-08-06 12:55:23.598029+05:30	1	Neutral	Uncategorized
217	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	SAMPAT - TMS - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 12:55:24.424051+05:30	2026-08-06 12:55:25.427743+05:30	1	Neutral	Uncategorized
218	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	IRCTC – Official Indian Railway Catering & Tourism Corporation Portal - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 12:55:25.427743+05:30	2026-08-06 12:56:17.438816+05:30	52	Neutral	Uncategorized
219	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	LockApp.exe	Windows Default Lock Screen	C:\\Windows\\SystemApps\\Microsoft.LockApp_cw5n1h2txyewy\\LockApp.exe	2026-08-06 12:56:18.424865+05:30	2026-08-06 12:56:41.437339+05:30	23	Neutral	Uncategorized
220	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	explorer.exe	UnlockingWindow	C:\\Windows\\explorer.exe	2026-08-06 12:56:48.429225+05:30	2026-08-06 12:56:50.449409+05:30	2	Neutral	Uncategorized
221	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	IRCTC – Official Indian Railway Catering & Tourism Corporation Portal - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 12:56:50.449409+05:30	2026-08-06 13:02:30.425697+05:30	339	Neutral	Uncategorized
222	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	LockApp.exe	Windows Default Lock Screen	C:\\Windows\\SystemApps\\Microsoft.LockApp_cw5n1h2txyewy\\LockApp.exe	2026-08-06 13:02:31.425161+05:30	2026-08-06 13:07:30.430745+05:30	299	Neutral	Uncategorized
223	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	LockApp.exe	Windows Default Lock Screen	C:\\Windows\\SystemApps\\Microsoft.LockApp_cw5n1h2txyewy\\LockApp.exe	2026-08-06 14:16:29.431788+05:30	2026-08-06 14:16:32.426975+05:30	2	Neutral	Uncategorized
224	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	LockApp.exe	Windows Default Lock Screen	C:\\Windows\\SystemApps\\Microsoft.LockApp_cw5n1h2txyewy\\LockApp.exe	2026-08-06 14:17:32.431317+05:30	2026-08-06 14:22:01.431584+05:30	269	Neutral	Uncategorized
225	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	IRCTC – Official Indian Railway Catering & Tourism Corporation Portal - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:22:21.438554+05:30	2026-08-06 14:23:17.43817+05:30	55	Neutral	Uncategorized
226	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	SAMPAT - TMS - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:23:17.43817+05:30	2026-08-06 14:23:32.431845+05:30	14	Neutral	Uncategorized
227	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	IRCTC – Official Indian Railway Catering & Tourism Corporation Portal - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:23:32.431845+05:30	2026-08-06 14:24:16.719376+05:30	44	Neutral	Uncategorized
228	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | GBA M365 Health assessment discussion | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 14:24:17.438308+05:30	2026-08-06 14:24:20.670791+05:30	3	Neutral	Uncategorized
229	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | K, Natarajan | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 14:24:20.670791+05:30	2026-08-06 14:24:42.42997+05:30	21	Neutral	Uncategorized
230	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	IRCTC – Official Indian Railway Catering & Tourism Corporation Portal - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:24:42.42997+05:30	2026-08-06 14:24:44.439586+05:30	2	Neutral	Uncategorized
231	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	SAMPAT - TMS - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:24:44.439586+05:30	2026-08-06 14:26:33.431315+05:30	108	Neutral	Uncategorized
232	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	IRCTC – Official Indian Railway Catering & Tourism Corporation Portal - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:26:33.431315+05:30	2026-08-06 14:26:52.431888+05:30	19	Neutral	Uncategorized
233	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	New Private Tab - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:26:52.431888+05:30	2026-08-06 14:26:54.437323+05:30	2	Neutral	Uncategorized
234	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Private New Tab - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:26:54.437323+05:30	2026-08-06 14:26:55.460763+05:30	1	Neutral	Uncategorized
235	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	pnr status - Brave Search - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:26:55.460763+05:30	2026-08-06 14:31:54.428687+05:30	298	Neutral	Uncategorized
236	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	pnr status - Brave Search - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:32:10.429553+05:30	2026-08-06 14:32:12.439096+05:30	2	Neutral	Uncategorized
237	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Welcome to Indian Railway Passenger Reservation Enquiry - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:32:12.439096+05:30	2026-08-06 14:32:14.443024+05:30	2	Neutral	Uncategorized
238	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | K, Natarajan | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 14:32:14.443024+05:30	2026-08-06 14:32:42.431474+05:30	27	Neutral	Uncategorized
239	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	OUTLOOK.EXE	Inbox - cloudsupport3@amvionlabs.com - Outlook	C:\\Program Files\\Microsoft Office\\root\\Office16\\OUTLOOK.EXE	2026-08-06 14:32:44.429733+05:30	2026-08-06 14:32:59.434428+05:30	15	Neutral	Uncategorized
240	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ShellExperienceHost.exe	Quick settings	C:\\Windows\\SystemApps\\ShellExperienceHost_cw5n1h2txyewy\\ShellExperienceHost.exe	2026-08-06 14:33:00.432996+05:30	2026-08-06 14:33:19.44732+05:30	19	Neutral	Uncategorized
241	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	explorer.exe	Unknown Window	C:\\Windows\\explorer.exe	2026-08-06 14:33:19.44732+05:30	2026-08-06 14:33:20.461902+05:30	1	Neutral	Uncategorized
242	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Welcome to Indian Railway Passenger Reservation Enquiry - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:33:20.461902+05:30	2026-08-06 14:33:22.428377+05:30	1	Neutral	Uncategorized
243	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	New Private Tab - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:33:22.428377+05:30	2026-08-06 14:33:24.430285+05:30	2	Neutral	Uncategorized
244	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Private New Tab - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:33:24.430285+05:30	2026-08-06 14:33:25.438786+05:30	1	Neutral	Uncategorized
245	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	YouTube - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:33:25.438786+05:30	2026-08-06 14:36:17.476274+05:30	172	Neutral	Uncategorized
246	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	explorer.exe	Unknown Window	C:\\Windows\\explorer.exe	2026-08-06 14:36:17.476274+05:30	2026-08-06 14:36:20.430073+05:30	2	Neutral	Uncategorized
247	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	🔴LIVE: Udhayanidhi Stalin Press Meet | வேளாண் பட்ஜெட் குறித்து உதயநிதி ஸ்டாலின் பேட்டி | N18L - YouTube - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:36:20.430073+05:30	2026-08-06 14:36:29.431404+05:30	9	Neutral	Uncategorized
248	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	tamil songs - YouTube - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:36:29.431404+05:30	2026-08-06 14:36:35.433638+05:30	6	Neutral	Uncategorized
249	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	🔴LIVE: Udhayanidhi Stalin Press Meet | வேளாண் பட்ஜெட் குறித்து உதயநிதி ஸ்டாலின் பேட்டி | N18L - YouTube - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:36:35.433638+05:30	2026-08-06 14:36:39.459816+05:30	4	Neutral	Uncategorized
250	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Vaa Vaathi Full Video Song | Vaathi Movie | Dhanush, Samyuktha | GV Prakash Kumar | Venky Atluri - YouTube - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:36:39.459816+05:30	2026-08-06 14:36:42.438667+05:30	2	Neutral	Uncategorized
251	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Welcome to Indian Railway Passenger Reservation Enquiry - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:36:42.438667+05:30	2026-08-06 14:37:58.448327+05:30	76	Neutral	Uncategorized
252	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Untitled - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:37:58.448327+05:30	2026-08-06 14:37:59.449565+05:30	1	Neutral	Uncategorized
253	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	NTES - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:37:59.449565+05:30	2026-08-06 14:38:48.429902+05:30	48	Neutral	Uncategorized
254	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Welcome to Indian Railway Passenger Reservation Enquiry - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:38:48.429902+05:30	2026-08-06 14:38:52.428927+05:30	3	Neutral	Uncategorized
255	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Vaa Vaathi Full Video Song | Vaathi Movie | Dhanush, Samyuktha | GV Prakash Kumar | Venky Atluri - YouTube - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:38:52.428927+05:30	2026-08-06 14:38:53.442862+05:30	1	Neutral	Uncategorized
256	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	IRCTC – Official Indian Railway Catering & Tourism Corporation Portal - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:38:53.442862+05:30	2026-08-06 14:40:21.428794+05:30	87	Neutral	Uncategorized
257	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	NTES - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:40:21.428794+05:30	2026-08-06 14:40:23.440699+05:30	2	Neutral	Uncategorized
258	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Hey Minnale - Video Song | Amaran | Sivakarthikeyan, Sai Pallavi | GV Prakash | Rajkumar Periasamy - YouTube - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:40:23.440699+05:30	2026-08-06 14:40:25.427937+05:30	1	Neutral	Uncategorized
259	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Welcome to Indian Railway Passenger Reservation Enquiry - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:40:25.427937+05:30	2026-08-06 14:40:41.438328+05:30	16	Neutral	Uncategorized
260	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ShellExperienceHost.exe	Quick settings	C:\\Windows\\SystemApps\\ShellExperienceHost_cw5n1h2txyewy\\ShellExperienceHost.exe	2026-08-06 14:40:41.438328+05:30	2026-08-06 14:41:39.446531+05:30	58	Neutral	Uncategorized
261	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Hey Minnale - Video Song | Amaran | Sivakarthikeyan, Sai Pallavi | GV Prakash | Rajkumar Periasamy - YouTube - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:41:39.446531+05:30	2026-08-06 14:41:48.43754+05:30	8	Neutral	Uncategorized
262	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	IRCTC – Official Indian Railway Catering & Tourism Corporation Portal - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:41:48.43754+05:30	2026-08-06 14:41:49.517041+05:30	1	Neutral	Uncategorized
263	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Hey Minnale - Video Song | Amaran | Sivakarthikeyan, Sai Pallavi | GV Prakash | Rajkumar Periasamy - YouTube - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:41:49.517041+05:30	2026-08-06 14:41:52.435478+05:30	2	Neutral	Uncategorized
264	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Hey Minnale - Video Song | Amaran | Sivakarthikeyan, Sai Pallavi | GV Prakash | Rajkumar Periasamy - YouTube - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:41:53.43317+05:30	2026-08-06 14:42:05.431987+05:30	11	Neutral	Uncategorized
265	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Welcome to Indian Railway Passenger Reservation Enquiry - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:42:05.431987+05:30	2026-08-06 14:42:06.468029+05:30	1	Neutral	Uncategorized
266	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Hey Minnale - Video Song | Amaran | Sivakarthikeyan, Sai Pallavi | GV Prakash | Rajkumar Periasamy - YouTube - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:42:06.468029+05:30	2026-08-06 14:42:09.436363+05:30	2	Neutral	Uncategorized
267	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	IRCTC – Official Indian Railway Catering & Tourism Corporation Portal - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:42:09.436363+05:30	2026-08-06 14:43:08.435764+05:30	58	Neutral	Uncategorized
268	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Jana Nayagan - Raavana Mavandaa Lyrical | Thalapathy Vijay | Pooja Hegde | H Vinoth | Anirudh | KVN - YouTube - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:43:08.435764+05:30	2026-08-06 14:43:14.43778+05:30	6	Neutral	Uncategorized
269	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	IRCTC – Official Indian Railway Catering & Tourism Corporation Portal - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:43:14.43778+05:30	2026-08-06 14:43:15.484985+05:30	1	Neutral	Uncategorized
270	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	SAMPAT - TMS - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:43:15.484985+05:30	2026-08-06 14:43:17.432258+05:30	1	Neutral	Uncategorized
271	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	IRCTC – Official Indian Railway Catering & Tourism Corporation Portal - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:43:17.432258+05:30	2026-08-06 14:44:32.450915+05:30	75	Neutral	Uncategorized
272	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Dharmadurai - Aandipatti Video Song | Vijay Sethupathi, Aishwarya Rajesh | Yuvan Shankar Raja - YouTube - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:44:32.450915+05:30	2026-08-06 14:45:13.44835+05:30	40	Neutral	Uncategorized
273	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Welcome to Indian Railway Passenger Reservation Enquiry - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:45:13.44835+05:30	2026-08-06 14:46:13.431839+05:30	59	Neutral	Uncategorized
274	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Dharmadurai - Aandipatti Video Song | Vijay Sethupathi, Aishwarya Rajesh | Yuvan Shankar Raja - YouTube - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:46:13.431839+05:30	2026-08-06 14:46:18.449416+05:30	5	Neutral	Uncategorized
275	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Welcome to Indian Railway Passenger Reservation Enquiry - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:46:18.449416+05:30	2026-08-06 14:46:21.434712+05:30	2	Neutral	Uncategorized
276	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Dharmadurai - Aandipatti Video Song | Vijay Sethupathi, Aishwarya Rajesh | Yuvan Shankar Raja - YouTube - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:46:21.434712+05:30	2026-08-06 14:46:22.460052+05:30	1	Neutral	Uncategorized
277	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Dharmadurai - Aandipatti Video Song | Vijay Sethupathi, Aishwarya Rajesh | Yuvan Shankar Raja - YouTube - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:46:23.427704+05:30	2026-08-06 14:46:30.429058+05:30	7	Neutral	Uncategorized
278	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	New Private Tab - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:46:30.429058+05:30	2026-08-06 14:46:42.43859+05:30	12	Neutral	Uncategorized
279	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Dharmadurai - Aandipatti Video Song | Vijay Sethupathi, Aishwarya Rajesh | Yuvan Shankar Raja - YouTube - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:46:42.43859+05:30	2026-08-06 14:47:31.438929+05:30	49	Neutral	Uncategorized
280	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	New Private Tab - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:47:31.438929+05:30	2026-08-06 14:48:39.431763+05:30	67	Neutral	Uncategorized
281	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Dharmadurai - Aandipatti Video Song | Vijay Sethupathi, Aishwarya Rajesh | Yuvan Shankar Raja - YouTube - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:48:39.431763+05:30	2026-08-06 14:48:43.431452+05:30	3	Neutral	Uncategorized
282	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	New Private Tab - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:48:43.431452+05:30	2026-08-06 14:48:51.44092+05:30	8	Neutral	Uncategorized
283	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Dharmadurai - Aandipatti Video Song | Vijay Sethupathi, Aishwarya Rajesh | Yuvan Shankar Raja - YouTube - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:48:51.44092+05:30	2026-08-06 14:49:04.436098+05:30	12	Neutral	Uncategorized
284	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	New Private Tab - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:49:04.436098+05:30	2026-08-06 14:49:06.438153+05:30	2	Neutral	Uncategorized
285	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Dharmadurai - Aandipatti Video Song | Vijay Sethupathi, Aishwarya Rajesh | Yuvan Shankar Raja - YouTube - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:49:06.438153+05:30	2026-08-06 14:49:15.54565+05:30	9	Neutral	Uncategorized
286	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | K, Natarajan | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 14:49:15.54565+05:30	2026-08-06 14:49:20.43404+05:30	4	Neutral	Uncategorized
287	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | An Virtual Machine Issue | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 14:49:20.43404+05:30	2026-08-06 14:49:22.443485+05:30	2	Neutral	Uncategorized
288	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Dharmadurai - Aandipatti Video Song | Vijay Sethupathi, Aishwarya Rajesh | Yuvan Shankar Raja - YouTube - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:49:22.443485+05:30	2026-08-06 14:49:54.427062+05:30	31	Neutral	Uncategorized
289	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	New Private Tab - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:49:54.427062+05:30	2026-08-06 14:49:56.441257+05:30	2	Neutral	Uncategorized
290	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Dharmadurai - Aandipatti Video Song | Vijay Sethupathi, Aishwarya Rajesh | Yuvan Shankar Raja - YouTube - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:49:56.441257+05:30	2026-08-06 14:50:06.536978+05:30	10	Neutral	Uncategorized
291	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	New Private Tab - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:50:06.536978+05:30	2026-08-06 14:50:11.428042+05:30	4	Neutral	Uncategorized
292	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Dharmadurai - Aandipatti Video Song | Vijay Sethupathi, Aishwarya Rajesh | Yuvan Shankar Raja - YouTube - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:50:11.428042+05:30	2026-08-06 14:50:19.430392+05:30	8	Neutral	Uncategorized
293	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	explorer.exe	Unknown Window	C:\\Windows\\explorer.exe	2026-08-06 14:50:19.430392+05:30	2026-08-06 14:50:20.437987+05:30	1	Neutral	Uncategorized
294	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Dharmadurai - Aandipatti Video Song | Vijay Sethupathi, Aishwarya Rajesh | Yuvan Shankar Raja - YouTube - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:50:20.437987+05:30	2026-08-06 14:50:25.437854+05:30	4	Neutral	Uncategorized
295	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	New Private Tab - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:50:25.437854+05:30	2026-08-06 14:50:27.430387+05:30	1	Neutral	Uncategorized
296	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	explorer.exe	Unknown Window	C:\\Windows\\explorer.exe	2026-08-06 14:50:27.430387+05:30	2026-08-06 14:50:29.436022+05:30	2	Neutral	Uncategorized
297	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	OUTLOOK.EXE	Inbox - cloudsupport3@amvionlabs.com - Outlook	C:\\Program Files\\Microsoft Office\\root\\Office16\\OUTLOOK.EXE	2026-08-06 14:50:29.436022+05:30	2026-08-06 14:50:38.429989+05:30	8	Neutral	Uncategorized
298	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	explorer.exe	Unknown Window	C:\\Windows\\explorer.exe	2026-08-06 14:50:38.429989+05:30	2026-08-06 14:50:40.440427+05:30	2	Neutral	Uncategorized
299	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	IRCTC – Official Indian Railway Catering & Tourism Corporation Portal - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:50:40.440427+05:30	2026-08-06 14:50:41.441058+05:30	1	Neutral	Uncategorized
300	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Welcome to Indian Railway Passenger Reservation Enquiry - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:50:41.441058+05:30	2026-08-06 14:50:46.428635+05:30	4	Neutral	Uncategorized
301	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	SAMPAT - TMS - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:50:46.428635+05:30	2026-08-06 14:52:01.433574+05:30	75	Neutral	Uncategorized
302	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Welcome to Indian Railway Passenger Reservation Enquiry - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:52:01.433574+05:30	2026-08-06 14:52:37.439593+05:30	36	Neutral	Uncategorized
303	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	IRCTC – Official Indian Railway Catering & Tourism Corporation Portal - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:52:37.439593+05:30	2026-08-06 14:53:15.440846+05:30	38	Neutral	Uncategorized
304	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	SAMPAT - TMS - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:53:15.440846+05:30	2026-08-06 14:53:17.427445+05:30	1	Neutral	Uncategorized
443	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	explorer.exe	Task Switching	C:\\Windows\\explorer.exe	2026-08-06 15:27:01.439795+05:30	2026-08-06 15:27:05.437643+05:30	3	Neutral	Uncategorized
305	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	IRCTC – Official Indian Railway Catering & Tourism Corporation Portal - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:53:17.427445+05:30	2026-08-06 14:53:29.429261+05:30	12	Neutral	Uncategorized
306	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Welcome to Indian Railway Passenger Reservation Enquiry - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:53:29.429261+05:30	2026-08-06 14:53:30.440472+05:30	1	Neutral	Uncategorized
307	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	IRCTC – Official Indian Railway Catering & Tourism Corporation Portal - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:53:30.440472+05:30	2026-08-06 14:53:38.428849+05:30	7	Neutral	Uncategorized
308	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	SAMPAT - TMS - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:53:38.428849+05:30	2026-08-06 14:53:39.435378+05:30	1	Neutral	Uncategorized
309	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	IRCTC – Official Indian Railway Catering & Tourism Corporation Portal - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:53:39.435378+05:30	2026-08-06 14:55:13.436407+05:30	94	Neutral	Uncategorized
310	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Welcome to Indian Railway Passenger Reservation Enquiry - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 14:55:13.436407+05:30	2026-08-06 14:55:15.434334+05:30	1	Neutral	Uncategorized
311	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | An Virtual Machine Issue | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 14:55:15.434334+05:30	2026-08-06 14:55:17.5736+05:30	2	Neutral	Uncategorized
312	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | K, Natarajan | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 14:55:17.5736+05:30	2026-08-06 15:00:16.438043+05:30	298	Neutral	Uncategorized
313	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | K, Natarajan | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 15:03:26.427898+05:30	2026-08-06 15:03:27.471672+05:30	1	Neutral	Uncategorized
314	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Welcome to Indian Railway Passenger Reservation Enquiry - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 15:03:27.471672+05:30	2026-08-06 15:03:33.438982+05:30	5	Neutral	Uncategorized
315	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	New Private Tab - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 15:03:33.438982+05:30	2026-08-06 15:03:35.439917+05:30	2	Neutral	Uncategorized
316	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Welcome to Indian Railway Passenger Reservation Enquiry - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 15:03:35.439917+05:30	2026-08-06 15:03:36.466802+05:30	1	Neutral	Uncategorized
669	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	New Tab - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 17:08:56.437159+05:30	2026-08-06 17:09:02.438364+05:30	6	Neutral	Uncategorized
317	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Lubber Pandhu - Chillanjirukkiye Video Song | Harish Kalyan, Attakathi Dinesh | Sean Roldan - YouTube - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 15:03:37.433098+05:30	2026-08-06 15:04:02.427862+05:30	24	Neutral	Uncategorized
318	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Seeru - Vaa Vasuki Video | Jiiva, Riya Suman | D. Imman - YouTube - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 15:04:02.427862+05:30	2026-08-06 15:04:07.441023+05:30	5	Neutral	Uncategorized
319	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	New Private Tab - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 15:04:07.441023+05:30	2026-08-06 15:04:08.499078+05:30	1	Neutral	Uncategorized
320	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Seeru - Vaa Vasuki Video | Jiiva, Riya Suman | D. Imman - YouTube - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 15:04:08.499078+05:30	2026-08-06 15:04:14.431062+05:30	5	Neutral	Uncategorized
321	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	New Private Tab - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 15:04:14.431062+05:30	2026-08-06 15:05:10.428839+05:30	55	Neutral	Uncategorized
322	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Private New Tab - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 15:05:10.428839+05:30	2026-08-06 15:05:11.446859+05:30	1	Neutral	Uncategorized
323	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	third cave coffee - Brave Search - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 15:05:11.446859+05:30	2026-08-06 15:05:20.433911+05:30	8	Neutral	Uncategorized
324	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Best Cafe near me | Nearby Coffee House | Third Wave Coffee - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 15:05:20.433911+05:30	2026-08-06 15:05:51.438334+05:30	31	Neutral	Uncategorized
325	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Coffee shops nearby Madhapur | Third Wave Coffee - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 15:05:51.438334+05:30	2026-08-06 15:05:59.436459+05:30	7	Neutral	Uncategorized
326	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Best Coffee house Cafe in Madhapur | Third Wave Coffee - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 15:05:59.436459+05:30	2026-08-06 15:06:06.428744+05:30	6	Neutral	Uncategorized
327	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Coffee shops nearby Madhapur | Third Wave Coffee - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 15:06:06.428744+05:30	2026-08-06 15:06:07.437048+05:30	1	Neutral	Uncategorized
328	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	third cave coffee - Brave Search - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 15:06:07.437048+05:30	2026-08-06 15:06:13.432199+05:30	5	Neutral	Uncategorized
329	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Coffee Cave | We Bare Bears Wiki | Fandom - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 15:06:13.432199+05:30	2026-08-06 15:06:20.432835+05:30	7	Neutral	Uncategorized
330	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	third cave coffee - Brave Search - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 15:06:20.432835+05:30	2026-08-06 15:06:32.434652+05:30	12	Neutral	Uncategorized
331	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	third cave coffee guindy kathirpara - Brave Search - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 15:06:32.434652+05:30	2026-08-06 15:06:46.442011+05:30	14	Neutral	Uncategorized
332	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Third Wave Coffee | Kathipara – Best coffee brand in India | Third Wave Coffee Roasters - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 15:06:46.442011+05:30	2026-08-06 15:06:55.439555+05:30	8	Neutral	Uncategorized
333	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Untitled - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 15:06:55.439555+05:30	2026-08-06 15:06:56.442066+05:30	1	Neutral	Uncategorized
334	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Best coffee brands in India | Third Wave Coffee Roasters - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 15:06:56.442066+05:30	2026-08-06 15:07:05.437608+05:30	8	Neutral	Uncategorized
335	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Best coffee brand in India | Third Wave Coffee Roasters - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 15:07:05.437608+05:30	2026-08-06 15:07:10.429243+05:30	4	Neutral	Uncategorized
336	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Third Wave Coffee | Kathipara – Best coffee brand in India | Third Wave Coffee Roasters - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 15:07:10.429243+05:30	2026-08-06 15:07:11.432049+05:30	1	Neutral	Uncategorized
337	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Seeru - Vaa Vasuki Video | Jiiva, Riya Suman | D. Imman - YouTube - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 15:07:11.432049+05:30	2026-08-06 15:07:13.444342+05:30	2	Neutral	Uncategorized
338	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Seeru - Vaa Vasuki Video | Jiiva, Riya Suman | D. Imman - YouTube - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 15:07:14.431624+05:30	2026-08-06 15:07:23.438407+05:30	9	Neutral	Uncategorized
339	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	New Private Tab - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 15:07:23.438407+05:30	2026-08-06 15:07:40.520125+05:30	17	Neutral	Uncategorized
340	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Seeru - Vaa Vasuki Video | Jiiva, Riya Suman | D. Imman - YouTube - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 15:07:40.520125+05:30	2026-08-06 15:07:55.440096+05:30	14	Neutral	Uncategorized
341	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	New Private Tab - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 15:07:55.440096+05:30	2026-08-06 15:08:57.435281+05:30	61	Neutral	Uncategorized
342	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Kalari | Kedaya Video Song | Krishna, Vidya Pradeep | VV Prassanna | Kiran Chand - YouTube - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 15:08:57.435281+05:30	2026-08-06 15:09:00.611802+05:30	3	Neutral	Uncategorized
343	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	New Private Tab - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 15:09:00.611802+05:30	2026-08-06 15:09:48.436618+05:30	47	Neutral	Uncategorized
344	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Kalari | Kedaya Video Song | Krishna, Vidya Pradeep | VV Prassanna | Kiran Chand - YouTube - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 15:09:48.436618+05:30	2026-08-06 15:09:55.434297+05:30	6	Neutral	Uncategorized
345	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Theri Songs | En Jeevan Official Video Song | Vijay, Samantha | Atlee | G.V.Prakash Kumar - YouTube - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 15:09:55.434297+05:30	2026-08-06 15:10:01.434378+05:30	6	Neutral	Uncategorized
346	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	New Private Tab - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 15:10:01.434378+05:30	2026-08-06 15:10:35.432158+05:30	33	Neutral	Uncategorized
347	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	theri in telegu - Brave Search - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 15:10:36.430392+05:30	2026-08-06 15:10:48.428464+05:30	11	Neutral	Uncategorized
348	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Theri Songs | En Jeevan Official Video Song | Vijay, Samantha | Atlee | G.V.Prakash Kumar - YouTube - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 15:10:48.428464+05:30	2026-08-06 15:10:50.440473+05:30	2	Neutral	Uncategorized
349	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	New Private Tab - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 15:10:50.440473+05:30	2026-08-06 15:11:51.465906+05:30	61	Neutral	Uncategorized
350	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Theri Songs | En Jeevan Official Video Song | Vijay, Samantha | Atlee | G.V.Prakash Kumar - YouTube - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 15:11:51.465906+05:30	2026-08-06 15:12:03.440666+05:30	11	Neutral	Uncategorized
351	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	New Private Tab - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 15:12:03.440666+05:30	2026-08-06 15:12:05.459329+05:30	2	Neutral	Uncategorized
352	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Theri Songs | En Jeevan Official Video Song | Vijay, Samantha | Atlee | G.V.Prakash Kumar - YouTube - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 15:12:05.459329+05:30	2026-08-06 15:12:07.437501+05:30	1	Neutral	Uncategorized
353	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	New Private Tab - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 15:12:07.437501+05:30	2026-08-06 15:13:13.454152+05:30	66	Neutral	Uncategorized
354	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Theri Songs | En Jeevan Official Video Song | Vijay, Samantha | Atlee | G.V.Prakash Kumar - YouTube - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 15:13:13.454152+05:30	2026-08-06 15:13:19.4277+05:30	5	Neutral	Uncategorized
355	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	New Private Tab - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 15:13:19.4277+05:30	2026-08-06 15:14:45.429838+05:30	86	Neutral	Uncategorized
356	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Kanaa - Othaiyadi Pathayila Video | Arunraja Kamaraj | Dhibu Ninan Thomas - YouTube - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 15:14:45.429838+05:30	2026-08-06 15:14:53.436906+05:30	8	Neutral	Uncategorized
357	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Full Video: Ranjithame - Varisu (Tamil) | Thalapathy Vijay | Rashmika | Vamshi Paidipally | Thaman S - YouTube - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 15:14:53.436906+05:30	2026-08-06 15:15:00.429656+05:30	6	Neutral	Uncategorized
358	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	New Private Tab - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 15:15:00.429656+05:30	2026-08-06 15:15:43.434556+05:30	43	Neutral	Uncategorized
359	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Private New Tab - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 15:15:43.434556+05:30	2026-08-06 15:15:45.432751+05:30	1	Neutral	Uncategorized
360	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	cm vijay - Brave Search - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 15:15:45.432751+05:30	2026-08-06 15:16:03.440612+05:30	18	Neutral	Uncategorized
361	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	C. Joseph Vijay - Wikipedia - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 15:16:03.440612+05:30	2026-08-06 15:16:14.435818+05:30	10	Neutral	Uncategorized
362	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Priyamaanavale - Wikipedia - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 15:16:14.435818+05:30	2026-08-06 15:16:18.433925+05:30	3	Neutral	Uncategorized
363	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	C. Joseph Vijay - Wikipedia - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 15:16:18.433925+05:30	2026-08-06 15:16:20.441722+05:30	2	Neutral	Uncategorized
364	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	JosephVijay - C. Joseph Vijay - Wikipedia - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 15:16:20.441722+05:30	2026-08-06 15:16:23.44042+05:30	2	Neutral	Uncategorized
365	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Welcome to Indian Railway Passenger Reservation Enquiry - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 15:16:23.44042+05:30	2026-08-06 15:16:27.440114+05:30	3	Neutral	Uncategorized
366	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | K, Natarajan | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 15:16:28.431682+05:30	2026-08-06 15:17:55.437576+05:30	87	Neutral	Uncategorized
367	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Welcome to Indian Railway Passenger Reservation Enquiry - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 15:17:55.437576+05:30	2026-08-06 15:17:56.437888+05:30	1	Neutral	Uncategorized
368	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	explorer.exe	Task Switching	C:\\Windows\\explorer.exe	2026-08-06 15:17:56.437888+05:30	2026-08-06 15:17:58.4339+05:30	1	Neutral	Uncategorized
369	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	JosephVijay - C. Joseph Vijay - Wikipedia - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 15:17:58.4339+05:30	2026-08-06 15:18:00.43746+05:30	2	Neutral	Uncategorized
370	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Thegidi Songs | Vinmeen Video Song | Ashok Selvan, Janani Iyer | Nivas K Prasanna - YouTube - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 15:18:00.43746+05:30	2026-08-06 15:18:02.441212+05:30	2	Neutral	Uncategorized
372	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | K, Natarajan | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 15:18:04.644614+05:30	2026-08-06 15:18:06.430306+05:30	1	Neutral	Uncategorized
373	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	New Private Tab - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 15:18:06.430306+05:30	2026-08-06 15:18:09.435373+05:30	3	Neutral	Uncategorized
374	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Thegidi Songs | Vinmeen Video Song | Ashok Selvan, Janani Iyer | Nivas K Prasanna - YouTube - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 15:18:09.435373+05:30	2026-08-06 15:18:11.436489+05:30	2	Neutral	Uncategorized
375	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	New Private Tab - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 15:18:11.436489+05:30	2026-08-06 15:18:16.429763+05:30	4	Neutral	Uncategorized
376	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ShellExperienceHost.exe	Quick settings	C:\\Windows\\SystemApps\\ShellExperienceHost_cw5n1h2txyewy\\ShellExperienceHost.exe	2026-08-06 15:18:17.427984+05:30	2026-08-06 15:18:39.430352+05:30	22	Neutral	Uncategorized
377	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	New Private Tab - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 15:18:39.430352+05:30	2026-08-06 15:18:41.450129+05:30	2	Neutral	Uncategorized
378	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | K, Natarajan | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 15:18:41.450129+05:30	2026-08-06 15:19:10.430752+05:30	28	Neutral	Uncategorized
379	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	OUTLOOK.EXE	Inbox - cloudsupport3@amvionlabs.com - Outlook	C:\\Program Files\\Microsoft Office\\root\\Office16\\OUTLOOK.EXE	2026-08-06 15:19:10.430752+05:30	2026-08-06 15:19:17.427912+05:30	6	Neutral	Uncategorized
380	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	OUTLOOK.EXE	Junk - cloudsupport3@amvionlabs.com - Outlook	C:\\Program Files\\Microsoft Office\\root\\Office16\\OUTLOOK.EXE	2026-08-06 15:19:17.427912+05:30	2026-08-06 15:19:27.429809+05:30	10	Neutral	Uncategorized
381	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	OUTLOOK.EXE	Unknown Window	C:\\Program Files\\Microsoft Office\\root\\Office16\\OUTLOOK.EXE	2026-08-06 15:19:27.429809+05:30	2026-08-06 15:19:29.437447+05:30	2	Neutral	Uncategorized
382	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	OUTLOOK.EXE	Microsoft Outlook	C:\\Program Files\\Microsoft Office\\root\\Office16\\OUTLOOK.EXE	2026-08-06 15:19:29.437447+05:30	2026-08-06 15:19:31.436807+05:30	1	Neutral	Uncategorized
383	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	OUTLOOK.EXE	Junk - cloudsupport3@amvionlabs.com - Outlook	C:\\Program Files\\Microsoft Office\\root\\Office16\\OUTLOOK.EXE	2026-08-06 15:19:31.436807+05:30	2026-08-06 15:19:33.427476+05:30	1	Neutral	Uncategorized
384	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	OUTLOOK.EXE	Inbox - cloudsupport3@amvionlabs.com - Outlook	C:\\Program Files\\Microsoft Office\\root\\Office16\\OUTLOOK.EXE	2026-08-06 15:19:33.427476+05:30	2026-08-06 15:19:34.439971+05:30	1	Neutral	Uncategorized
385	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	OUTLOOK.EXE	Outlook Send/Receive Progress	C:\\Program Files\\Microsoft Office\\root\\Office16\\OUTLOOK.EXE	2026-08-06 15:19:34.439971+05:30	2026-08-06 15:19:35.44083+05:30	1	Neutral	Uncategorized
386	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	OUTLOOK.EXE	Unknown Window	C:\\Program Files\\Microsoft Office\\root\\Office16\\OUTLOOK.EXE	2026-08-06 15:19:35.44083+05:30	2026-08-06 15:19:37.435453+05:30	1	Neutral	Uncategorized
387	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	OUTLOOK.EXE	Outlook Send/Receive Progress	C:\\Program Files\\Microsoft Office\\root\\Office16\\OUTLOOK.EXE	2026-08-06 15:19:37.435453+05:30	2026-08-06 15:19:41.431805+05:30	3	Neutral	Uncategorized
388	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Defender Plan 1 vs 2 - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:19:41.431805+05:30	2026-08-06 15:19:44.432284+05:30	3	Neutral	Uncategorized
389	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	WhatsApp - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:19:44.432284+05:30	2026-08-06 15:19:45.444033+05:30	1	Neutral	Uncategorized
390	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	WhatsApp Web - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:19:45.444033+05:30	2026-08-06 15:19:48.432687+05:30	2	Neutral	Uncategorized
391	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	WhatsApp - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:19:48.432687+05:30	2026-08-06 15:19:50.432502+05:30	1	Neutral	Uncategorized
392	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Defender Plan 1 vs 2 - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:19:50.432502+05:30	2026-08-06 15:20:10.4314+05:30	19	Neutral	Uncategorized
393	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Cost calculator - Microsoft Azure - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:20:10.4314+05:30	2026-08-06 15:20:13.42781+05:30	2	Neutral	Uncategorized
394	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Defender Plan 1 vs 2 - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:20:13.42781+05:30	2026-08-06 15:20:15.431873+05:30	2	Neutral	Uncategorized
395	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	New Tab - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:20:15.431873+05:30	2026-08-06 15:20:23.457656+05:30	8	Neutral	Uncategorized
396	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Feed | LinkedIn - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:20:23.457656+05:30	2026-08-06 15:20:26.434404+05:30	2	Neutral	Uncategorized
397	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	New Incognito Tab - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:20:26.434404+05:30	2026-08-06 15:20:31.436133+05:30	5	Neutral	Uncategorized
398	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	images (320×218) - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:20:32.428298+05:30	2026-08-06 15:20:38.436958+05:30	6	Neutral	Uncategorized
399	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	LinkedIn Login, Sign in | LinkedIn - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:20:38.436958+05:30	2026-08-06 15:20:40.435557+05:30	1	Neutral	Uncategorized
400	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	images (320×218) - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:20:40.435557+05:30	2026-08-06 15:20:41.443923+05:30	1	Neutral	Uncategorized
401	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Feed | LinkedIn - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:20:41.443923+05:30	2026-08-06 15:20:51.431026+05:30	9	Neutral	Uncategorized
402	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	LinkedIn - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:20:51.431026+05:30	2026-08-06 15:20:56.42926+05:30	4	Neutral	Uncategorized
403	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	LinkedIn: Log In or Sign Up - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:20:56.42926+05:30	2026-08-06 15:21:06.434279+05:30	10	Neutral	Uncategorized
404	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Defender Plan 1 vs 2 - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:21:06.434279+05:30	2026-08-06 15:21:09.437653+05:30	3	Neutral	Uncategorized
405	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	New Incognito Tab - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:21:09.437653+05:30	2026-08-06 15:21:14.436086+05:30	4	Neutral	Uncategorized
406	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	LinkedIn: Log In or Sign Up - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:21:14.436086+05:30	2026-08-06 15:21:45.436515+05:30	31	Neutral	Uncategorized
407	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Sign in - Google Accounts - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:21:46.432675+05:30	2026-08-06 15:22:03.450536+05:30	17	Neutral	Uncategorized
408	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Welcome - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:22:03.450536+05:30	2026-08-06 15:22:14.430797+05:30	10	Neutral	Uncategorized
409	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Google Account - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:22:14.430797+05:30	2026-08-06 15:22:16.437141+05:30	2	Neutral	Uncategorized
410	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Account Recovery Options - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:22:16.437141+05:30	2026-08-06 15:22:20.437158+05:30	4	Neutral	Uncategorized
411	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Set a home address - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:22:20.437158+05:30	2026-08-06 15:22:23.432884+05:30	2	Neutral	Uncategorized
412	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Sign In - Google Accounts - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:22:23.432884+05:30	2026-08-06 15:22:29.431976+05:30	5	Neutral	Uncategorized
413	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Untitled - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:22:29.431976+05:30	2026-08-06 15:22:30.438005+05:30	1	Neutral	Uncategorized
414	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Sign In - Google Accounts - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:22:30.438005+05:30	2026-08-06 15:22:34.437708+05:30	3	Neutral	Uncategorized
415	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	LinkedIn: Log In or Sign Up - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:22:34.437708+05:30	2026-08-06 15:22:36.442938+05:30	2	Neutral	Uncategorized
416	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Feed | LinkedIn - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:22:36.442938+05:30	2026-08-06 15:22:41.438156+05:30	4	Neutral	Uncategorized
417	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Rohan B | LinkedIn - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:22:41.438156+05:30	2026-08-06 15:23:14.462052+05:30	33	Neutral	Uncategorized
418	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	New Private Tab - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 15:23:14.462052+05:30	2026-08-06 15:23:16.482157+05:30	2	Neutral	Uncategorized
419	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Thaaye Thaaye | Lyrical Video (Tamil) | Maharaja | Vijay Sethupathi | Anurag Kashyap |Mamta Mohandas - YouTube - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 15:23:16.482157+05:30	2026-08-06 15:23:20.441062+05:30	3	Neutral	Uncategorized
420	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	New Private Tab - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 15:23:20.441062+05:30	2026-08-06 15:23:22.434883+05:30	1	Neutral	Uncategorized
421	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Rohan B | LinkedIn - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:23:22.434883+05:30	2026-08-06 15:23:49.438414+05:30	27	Neutral	Uncategorized
422	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	msedge.exe	PROD-SITE - Microsoft Azure and 1 more page - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-06 15:23:49.438414+05:30	2026-08-06 15:23:59.452566+05:30	10	Neutral	Uncategorized
423	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	msedge.exe	Login and 1 more page - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-06 15:23:59.452566+05:30	2026-08-06 15:24:01.446354+05:30	1	Neutral	Uncategorized
424	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	msedge.exe	New tab and 2 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-06 15:24:01.446354+05:30	2026-08-06 15:24:20.438878+05:30	18	Neutral	Uncategorized
425	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	msedge.exe	microsoft learning portal - Search and 2 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-06 15:24:20.438878+05:30	2026-08-06 15:24:26.777181+05:30	6	Neutral	Uncategorized
426	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	msedge.exe	Training - Courses, Learning Paths, Modules | Microsoft Learn and 3 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-06 15:24:27.435062+05:30	2026-08-06 15:24:28.457241+05:30	1	Neutral	Uncategorized
427	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	msedge.exe	Training - Courses, Learning Paths, Modules | Microsoft Learn and 2 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-06 15:24:28.457241+05:30	2026-08-06 15:24:33.429681+05:30	4	Neutral	Uncategorized
428	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	msedge.exe	Sign in to your account and 2 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-06 15:24:33.429681+05:30	2026-08-06 15:24:42.43805+05:30	9	Neutral	Uncategorized
429	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	msedge.exe	Sign In | Microsoft Learn and 2 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-06 15:24:42.43805+05:30	2026-08-06 15:24:45.430962+05:30	2	Neutral	Uncategorized
430	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	msedge.exe	Training - Courses, Learning Paths, Modules | Microsoft Learn and 2 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-06 15:24:45.430962+05:30	2026-08-06 15:25:09.488357+05:30	24	Neutral	Uncategorized
431	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Welcome to Indian Railway Passenger Reservation Enquiry - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 15:25:10.428468+05:30	2026-08-06 15:25:12.42782+05:30	1	Neutral	Uncategorized
432	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	New Private Tab - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 15:25:12.42782+05:30	2026-08-06 15:25:16.432827+05:30	4	Neutral	Uncategorized
433	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Welcome to Indian Railway Passenger Reservation Enquiry - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 15:25:16.432827+05:30	2026-08-06 15:25:17.439722+05:30	1	Neutral	Uncategorized
434	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	IRCTC – Official Indian Railway Catering & Tourism Corporation Portal - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 15:25:17.439722+05:30	2026-08-06 15:25:18.441501+05:30	1	Neutral	Uncategorized
435	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Welcome to Indian Railway Passenger Reservation Enquiry - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 15:25:18.441501+05:30	2026-08-06 15:25:30.431083+05:30	11	Neutral	Uncategorized
436	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | K, Natarajan | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 15:25:30.431083+05:30	2026-08-06 15:26:37.430405+05:30	66	Neutral	Uncategorized
437	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	msedge.exe	Training - Courses, Learning Paths, Modules | Microsoft Learn and 2 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-06 15:26:37.430405+05:30	2026-08-06 15:26:42.437885+05:30	5	Neutral	Uncategorized
438	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	msedge.exe	Profile | Microsoft Learn and 2 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-06 15:26:42.437885+05:30	2026-08-06 15:26:43.441919+05:30	1	Neutral	Uncategorized
439	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	msedge.exe	RohanB-6910 | Microsoft Learn and 2 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-06 15:26:43.441919+05:30	2026-08-06 15:26:49.436479+05:30	5	Neutral	Uncategorized
440	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	msedge.exe	Credentials - rohanb-6910 | Microsoft Learn and 2 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-06 15:26:49.436479+05:30	2026-08-06 15:26:56.431242+05:30	6	Neutral	Uncategorized
441	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	msedge.exe	Microsoft Certified: Azure Administrator Associate - Certifications | Microsoft Learn and 2 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-06 15:26:56.431242+05:30	2026-08-06 15:27:00.431694+05:30	4	Neutral	Uncategorized
442	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	explorer.exe	Unknown Window	C:\\Windows\\explorer.exe	2026-08-06 15:27:00.431694+05:30	2026-08-06 15:27:01.439795+05:30	1	Neutral	Uncategorized
444	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Rohan B | LinkedIn - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:27:05.437643+05:30	2026-08-06 15:27:14.431744+05:30	8	Neutral	Uncategorized
445	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	explorer.exe	Task Switching	C:\\Windows\\explorer.exe	2026-08-06 15:27:15.428636+05:30	2026-08-06 15:27:16.428858+05:30	1	Neutral	Uncategorized
446	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	msedge.exe	Microsoft Certified: Azure Administrator Associate - Certifications | Microsoft Learn and 2 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-06 15:27:16.428858+05:30	2026-08-06 15:27:20.440981+05:30	4	Neutral	Uncategorized
447	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Rohan B | LinkedIn - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:27:21.442798+05:30	2026-08-06 15:27:36.442651+05:30	14	Neutral	Uncategorized
448	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	msedge.exe	Microsoft Certified: Azure Administrator Associate - Certifications | Microsoft Learn and 2 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-06 15:27:36.442651+05:30	2026-08-06 15:27:44.446535+05:30	8	Neutral	Uncategorized
449	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	msedge.exe	Credentials - rohanb-6910 | Microsoft Learn and 2 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-06 15:27:44.446535+05:30	2026-08-06 15:27:57.441115+05:30	12	Neutral	Uncategorized
450	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Rohan B | LinkedIn - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:27:58.438282+05:30	2026-08-06 15:28:00.438608+05:30	2	Neutral	Uncategorized
451	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	msedge.exe	Credentials - rohanb-6910 | Microsoft Learn and 2 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-06 15:28:00.438608+05:30	2026-08-06 15:28:07.430076+05:30	6	Neutral	Uncategorized
452	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Rohan B | LinkedIn - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:28:07.430076+05:30	2026-08-06 15:28:10.438765+05:30	3	Neutral	Uncategorized
453	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	msedge.exe	Credentials - rohanb-6910 | Microsoft Learn and 2 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-06 15:28:10.438765+05:30	2026-08-06 15:28:19.434725+05:30	8	Neutral	Uncategorized
454	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Rohan B | LinkedIn - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:28:19.434725+05:30	2026-08-06 15:28:22.433848+05:30	2	Neutral	Uncategorized
455	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	msedge.exe	Credentials - rohanb-6910 | Microsoft Learn and 2 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-06 15:28:22.433848+05:30	2026-08-06 15:28:28.435383+05:30	6	Neutral	Uncategorized
456	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Rohan B | LinkedIn - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:28:28.435383+05:30	2026-08-06 15:29:05.434967+05:30	36	Neutral	Uncategorized
457	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	(20) Notifications | LinkedIn - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:29:05.434967+05:30	2026-08-06 15:29:08.443024+05:30	3	Neutral	Uncategorized
458	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Notifications | LinkedIn - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:29:08.443024+05:30	2026-08-06 15:29:10.441984+05:30	1	Neutral	Uncategorized
459	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Rohan B | LinkedIn - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:29:10.441984+05:30	2026-08-06 15:29:12.434243+05:30	1	Neutral	Uncategorized
460	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Jobs | LinkedIn - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:29:12.434243+05:30	2026-08-06 15:29:13.442848+05:30	1	Neutral	Uncategorized
461	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Cloud Engineer | Cognizant | LinkedIn - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:29:13.442848+05:30	2026-08-06 15:29:23.427819+05:30	9	Neutral	Uncategorized
462	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Untitled - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:29:23.427819+05:30	2026-08-06 15:29:24.43804+05:30	1	Neutral	Uncategorized
463	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Cloud Engineer, Chennai, Tamil Nadu, India | Cognizant Careers - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:29:24.43804+05:30	2026-08-06 15:30:09.439768+05:30	45	Neutral	Uncategorized
464	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Cognizant Career Portal - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:30:09.439768+05:30	2026-08-06 15:30:33.430535+05:30	23	Neutral	Uncategorized
465	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Cost calculator - Microsoft Azure - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:30:33.430535+05:30	2026-08-06 15:30:34.451985+05:30	1	Neutral	Uncategorized
466	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Inbox (163) - rohan021218@gmail.com - Gmail - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:30:34.451985+05:30	2026-08-06 15:30:37.434526+05:30	2	Neutral	Uncategorized
467	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Inbox (164) - rohan021218@gmail.com - Gmail - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:30:37.434526+05:30	2026-08-06 15:30:39.437693+05:30	2	Neutral	Uncategorized
468	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Your secure sign in to access Cognizant India Careers - rohan021218@gmail.com - Gmail - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:30:39.437693+05:30	2026-08-06 15:30:43.43452+05:30	3	Neutral	Uncategorized
469	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	403 - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:30:44.434374+05:30	2026-08-06 15:30:46.439285+05:30	2	Neutral	Uncategorized
470	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Your secure sign in to access Cognizant India Careers - rohan021218@gmail.com - Gmail - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:30:46.439285+05:30	2026-08-06 15:30:57.441684+05:30	11	Neutral	Uncategorized
471	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Cognizant Career Portal - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:30:57.441684+05:30	2026-08-06 15:31:03.432841+05:30	5	Neutral	Uncategorized
472	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Your secure sign in to access Cognizant India Careers - rohan021218@gmail.com - Gmail - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:31:03.432841+05:30	2026-08-06 15:31:04.443606+05:30	1	Neutral	Uncategorized
473	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Untitled - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:31:04.443606+05:30	2026-08-06 15:31:08.429151+05:30	3	Neutral	Uncategorized
474	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Cognizant Career Portal - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:31:08.429151+05:30	2026-08-06 15:31:38.430593+05:30	30	Neutral	Uncategorized
475	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Your secure sign in to access Cognizant India Careers - rohan021218@gmail.com - Gmail - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:31:38.430593+05:30	2026-08-06 15:31:42.431338+05:30	4	Neutral	Uncategorized
476	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Inbox (163) - rohan021218@gmail.com - Gmail - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:31:42.431338+05:30	2026-08-06 15:32:35.430207+05:30	52	Neutral	Uncategorized
477	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Your secure sign in to access Cognizant India Careers - rohan021218@gmail.com - Gmail - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:32:35.430207+05:30	2026-08-06 15:32:43.438823+05:30	8	Neutral	Uncategorized
478	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	403 - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:32:43.438823+05:30	2026-08-06 15:32:50.46212+05:30	7	Neutral	Uncategorized
479	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Cognizant Career Portal - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:32:50.46212+05:30	2026-08-06 15:32:52.434776+05:30	1	Neutral	Uncategorized
480	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	New Incognito Tab - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:32:52.434776+05:30	2026-08-06 15:32:53.442141+05:30	1	Neutral	Uncategorized
481	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	403 - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:32:53.442141+05:30	2026-08-06 15:32:55.439005+05:30	1	Neutral	Uncategorized
482	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Cognizant Career Portal - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:32:55.439005+05:30	2026-08-06 15:33:05.432582+05:30	9	Neutral	Uncategorized
483	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Cloud Engineer, Chennai, Tamil Nadu, India | Cognizant Careers - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:33:05.432582+05:30	2026-08-06 15:33:17.440085+05:30	12	Neutral	Uncategorized
484	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Cognizant Career Portal - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:33:17.440085+05:30	2026-08-06 15:33:31.43066+05:30	13	Neutral	Uncategorized
485	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Your secure sign in to access Cognizant India Careers - rohan021218@gmail.com - Gmail - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:33:32.428538+05:30	2026-08-06 15:33:35.440412+05:30	3	Neutral	Uncategorized
486	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Inbox (163) - rohan021218@gmail.com - Gmail - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:33:35.440412+05:30	2026-08-06 15:33:36.461644+05:30	1	Neutral	Uncategorized
487	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Your secure sign in to access Cognizant India Careers - rohan021218@gmail.com - Gmail - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:33:36.461644+05:30	2026-08-06 15:33:40.433205+05:30	3	Neutral	Uncategorized
488	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Inbox (163) - rohan021218@gmail.com - Gmail - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:33:40.433205+05:30	2026-08-06 15:33:47.427543+05:30	6	Neutral	Uncategorized
489	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Your secure sign in to access Cognizant India Careers - rohan021218@gmail.com - Gmail - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:33:47.427543+05:30	2026-08-06 15:33:48.442526+05:30	1	Neutral	Uncategorized
490	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Inbox (163) - rohan021218@gmail.com - Gmail - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:33:48.442526+05:30	2026-08-06 15:33:50.4283+05:30	1	Neutral	Uncategorized
491	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Security alert for 021012rohan@gmail.com - rohan021218@gmail.com - Gmail - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:33:50.4283+05:30	2026-08-06 15:33:53.438727+05:30	3	Neutral	Uncategorized
492	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Inbox (162) - rohan021218@gmail.com - Gmail - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:33:53.438727+05:30	2026-08-06 15:33:54.449801+05:30	1	Neutral	Uncategorized
493	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Pricing Calculator | Microsoft Azure - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:33:54.449801+05:30	2026-08-06 15:33:56.433137+05:30	1	Neutral	Uncategorized
494	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Cognizant Career Portal - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:33:56.433137+05:30	2026-08-06 15:39:07.430663+05:30	310	Neutral	Uncategorized
495	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Cloud Engineer | Cognizant | LinkedIn - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:41:13.428534+05:30	2026-08-06 15:41:17.435445+05:30	4	Neutral	Uncategorized
496	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Notifications | LinkedIn - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:41:17.435445+05:30	2026-08-06 15:41:18.440379+05:30	1	Neutral	Uncategorized
497	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Rohan B | LinkedIn - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:41:18.440379+05:30	2026-08-06 15:41:20.442011+05:30	2	Neutral	Uncategorized
498	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Feed | LinkedIn - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:41:20.442011+05:30	2026-08-06 15:41:23.437413+05:30	2	Neutral	Uncategorized
499	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Rohan B | LinkedIn - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:41:23.437413+05:30	2026-08-06 15:42:00.431497+05:30	36	Neutral	Uncategorized
500	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Feed | LinkedIn - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:42:00.431497+05:30	2026-08-06 15:43:41.434112+05:30	101	Neutral	Uncategorized
501	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Notifications | LinkedIn - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:43:41.434112+05:30	2026-08-06 15:43:42.441937+05:30	1	Neutral	Uncategorized
502	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Messaging | LinkedIn - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:43:42.441937+05:30	2026-08-06 15:43:51.432266+05:30	8	Neutral	Uncategorized
503	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Cloud Engineer, Chennai, Tamil Nadu, India | Cognizant Careers - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:43:51.432266+05:30	2026-08-06 15:44:40.434788+05:30	49	Neutral	Uncategorized
504	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	403 - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:44:41.434381+05:30	2026-08-06 15:44:42.438904+05:30	1	Neutral	Uncategorized
505	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Messaging | LinkedIn - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:44:43.433522+05:30	2026-08-06 15:44:48.442354+05:30	5	Neutral	Uncategorized
506	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Feed | LinkedIn - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:44:48.442354+05:30	2026-08-06 15:44:52.441997+05:30	3	Neutral	Uncategorized
507	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Rohan B | LinkedIn - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:44:52.441997+05:30	2026-08-06 15:46:06.428409+05:30	73	Neutral	Uncategorized
508	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Cognizant Career Portal - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:46:06.428409+05:30	2026-08-06 15:46:30.433401+05:30	24	Neutral	Uncategorized
509	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Pricing Calculator | Microsoft Azure - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:46:30.433401+05:30	2026-08-06 15:46:32.431794+05:30	1	Neutral	Uncategorized
510	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Cognizant Career Portal - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:46:32.431794+05:30	2026-08-06 15:46:33.432402+05:30	1	Neutral	Uncategorized
511	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Rohan B | LinkedIn - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:46:33.432402+05:30	2026-08-06 15:46:35.437021+05:30	2	Neutral	Uncategorized
512	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Overview | LinkedIn - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:46:35.437021+05:30	2026-08-06 15:46:38.442898+05:30	3	Neutral	Uncategorized
513	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Audience analytics | LinkedIn - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:46:39.428156+05:30	2026-08-06 15:46:51.443781+05:30	12	Neutral	Uncategorized
514	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Overview | LinkedIn - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:46:51.443781+05:30	2026-08-06 15:46:56.439634+05:30	4	Neutral	Uncategorized
515	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Rohan B | LinkedIn - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:46:56.439634+05:30	2026-08-06 15:47:06.431461+05:30	9	Neutral	Uncategorized
516	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	(1) Notifications | LinkedIn - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:47:06.431461+05:30	2026-08-06 15:47:09.436338+05:30	3	Neutral	Uncategorized
517	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Notifications | LinkedIn - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:47:09.436338+05:30	2026-08-06 15:47:13.429055+05:30	3	Neutral	Uncategorized
518	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Feed | LinkedIn - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:47:13.429055+05:30	2026-08-06 15:47:18.438095+05:30	5	Neutral	Uncategorized
519	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Madhan Kumar G | LinkedIn - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:47:19.434275+05:30	2026-08-06 15:47:46.433531+05:30	26	Neutral	Uncategorized
520	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Rohan B | LinkedIn - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:47:46.433531+05:30	2026-08-06 15:47:47.437297+05:30	1	Neutral	Uncategorized
521	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Post | LinkedIn - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:47:47.437297+05:30	2026-08-06 15:48:13.433032+05:30	25	Neutral	Uncategorized
522	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Madhan Kumar G | LinkedIn - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:48:13.433032+05:30	2026-08-06 15:48:29.438322+05:30	16	Neutral	Uncategorized
523	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Activity | Madhan Kumar G | LinkedIn - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:48:30.434632+05:30	2026-08-06 15:48:43.442572+05:30	13	Neutral	Uncategorized
524	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Madhan Kumar G | LinkedIn - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:48:43.442572+05:30	2026-08-06 15:48:51.435724+05:30	7	Neutral	Uncategorized
525	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Feed | LinkedIn - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:48:51.435724+05:30	2026-08-06 15:49:35.438528+05:30	44	Neutral	Uncategorized
526	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Rohan B | LinkedIn - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:49:35.438528+05:30	2026-08-06 15:49:36.442213+05:30	1	Neutral	Uncategorized
527	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Roshini Baskaran | LinkedIn - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:49:36.442213+05:30	2026-08-06 15:49:52.432339+05:30	15	Neutral	Uncategorized
528	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Rohan B | LinkedIn - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:49:52.432339+05:30	2026-08-06 15:50:06.442701+05:30	14	Neutral	Uncategorized
529	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	LinkedIn - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:50:06.442701+05:30	2026-08-06 15:50:29.429896+05:30	22	Neutral	Uncategorized
530	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	OUTLOOK.EXE	Inbox - cloudsupport3@amvionlabs.com - Outlook	C:\\Program Files\\Microsoft Office\\root\\Office16\\OUTLOOK.EXE	2026-08-06 15:50:29.429896+05:30	2026-08-06 15:50:39.436887+05:30	10	Neutral	Uncategorized
531	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	explorer.exe	Task Switching	C:\\Windows\\explorer.exe	2026-08-06 15:50:40.435346+05:30	2026-08-06 15:50:41.436402+05:30	1	Neutral	Uncategorized
532	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	LinkedIn - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:50:41.436402+05:30	2026-08-06 15:50:48.439382+05:30	7	Neutral	Uncategorized
533	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Rohan B | LinkedIn - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:50:48.439382+05:30	2026-08-06 15:50:59.434167+05:30	10	Neutral	Uncategorized
534	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	linkedin.com/analytics/profile-views/ - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:50:59.434167+05:30	2026-08-06 15:51:08.444584+05:30	9	Neutral	Uncategorized
535	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Purushothaman Gopal | LinkedIn - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:51:09.430237+05:30	2026-08-06 15:51:17.431771+05:30	8	Neutral	Uncategorized
536	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Sambavanathan A | LinkedIn - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:51:18.430945+05:30	2026-08-06 15:54:17.431585+05:30	179	Neutral	Uncategorized
537	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Feed | LinkedIn - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 15:54:17.431585+05:30	2026-08-06 15:55:26.713887+05:30	69	Neutral	Uncategorized
538	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | K, Natarajan | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 15:55:26.713887+05:30	2026-08-06 15:55:35.441815+05:30	8	Neutral	Uncategorized
539	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | Rohan B (You) | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 15:55:35.441815+05:30	2026-08-06 15:58:51.428571+05:30	195	Neutral	Uncategorized
540	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Search | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 15:58:51.428571+05:30	2026-08-06 15:58:56.446802+05:30	5	Neutral	Uncategorized
541	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 15:58:56.446802+05:30	2026-08-06 15:58:57.649665+05:30	1	Neutral	Uncategorized
542	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | Rohan B (You) | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 15:58:57.649665+05:30	2026-08-06 16:00:18.428279+05:30	80	Neutral	Uncategorized
543	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | Harish S | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 16:00:18.428279+05:30	2026-08-06 16:00:20.778666+05:30	2	Neutral	Uncategorized
544	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 16:00:21.441394+05:30	2026-08-06 16:00:23.450026+05:30	2	Neutral	Uncategorized
545	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ShellExperienceHost.exe	Quick settings	C:\\Windows\\SystemApps\\ShellExperienceHost_cw5n1h2txyewy\\ShellExperienceHost.exe	2026-08-06 16:00:24.440561+05:30	2026-08-06 16:00:44.434582+05:30	19	Neutral	Uncategorized
546	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Harish S | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 16:00:44.434582+05:30	2026-08-06 16:00:46.438855+05:30	2	Neutral	Uncategorized
547	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | Harish S | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 16:00:46.438855+05:30	2026-08-06 16:00:49.431599+05:30	2	Neutral	Uncategorized
548	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 16:00:49.431599+05:30	2026-08-06 16:00:51.429356+05:30	1	Neutral	Uncategorized
549	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Harish S | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 16:00:51.429356+05:30	2026-08-06 16:01:02.450281+05:30	11	Neutral	Uncategorized
550	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	explorer.exe	Unknown Window	C:\\Windows\\explorer.exe	2026-08-06 16:01:02.450281+05:30	2026-08-06 16:01:03.463879+05:30	1	Neutral	Uncategorized
551	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ShellExperienceHost.exe	Quick settings	C:\\Windows\\SystemApps\\ShellExperienceHost_cw5n1h2txyewy\\ShellExperienceHost.exe	2026-08-06 16:01:03.463879+05:30	2026-08-06 16:01:06.430386+05:30	2	Neutral	Uncategorized
552	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Harish S | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 16:01:06.430386+05:30	2026-08-06 16:01:41.433081+05:30	35	Neutral	Uncategorized
553	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | Harish S | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 16:01:41.433081+05:30	2026-08-06 16:01:43.440083+05:30	2	Neutral	Uncategorized
554	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | K, Natarajan | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 16:01:43.440083+05:30	2026-08-06 16:01:45.428162+05:30	1	Neutral	Uncategorized
555	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | Harish S | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 16:01:45.428162+05:30	2026-08-06 16:01:56.445527+05:30	11	Neutral	Uncategorized
556	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | Rohan B (You) | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 16:01:57.43563+05:30	2026-08-06 16:02:00.432701+05:30	2	Neutral	Uncategorized
557	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | Harish S | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 16:02:00.432701+05:30	2026-08-06 16:02:06.431958+05:30	5	Neutral	Uncategorized
558	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	LockApp.exe	Windows Default Lock Screen	C:\\Windows\\SystemApps\\Microsoft.LockApp_cw5n1h2txyewy\\LockApp.exe	2026-08-06 16:02:07.427983+05:30	2026-08-06 16:07:06.442286+05:30	299	Neutral	Uncategorized
559	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	LockApp.exe	Windows Default Lock Screen	C:\\Windows\\SystemApps\\Microsoft.LockApp_cw5n1h2txyewy\\LockApp.exe	2026-08-06 16:31:00.451508+05:30	2026-08-06 16:31:02.452427+05:30	2	Neutral	Uncategorized
560	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | Harish S | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 16:31:07.443779+05:30	2026-08-06 16:31:09.434003+05:30	1	Neutral	Uncategorized
561	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | Rohan B (You) | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 16:31:09.434003+05:30	2026-08-06 16:32:23.430095+05:30	73	Neutral	Uncategorized
562	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | Harish S | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 16:32:23.430095+05:30	2026-08-06 16:32:26.438523+05:30	3	Neutral	Uncategorized
563	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | Rohan B (You) | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 16:32:26.438523+05:30	2026-08-06 16:32:31.430174+05:30	4	Neutral	Uncategorized
564	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | sandeep venkatachalam | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 16:32:31.430174+05:30	2026-08-06 16:32:53.433598+05:30	22	Neutral	Uncategorized
565	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | Harish S | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 16:32:53.433598+05:30	2026-08-06 16:32:55.428371+05:30	1	Neutral	Uncategorized
566	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | sandeep venkatachalam | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 16:32:55.428371+05:30	2026-08-06 16:32:58.428741+05:30	3	Neutral	Uncategorized
567	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Community | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 16:32:58.428741+05:30	2026-08-06 16:33:00.428942+05:30	2	Neutral	Uncategorized
568	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Meet | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 16:33:00.428942+05:30	2026-08-06 16:33:04.442815+05:30	4	Neutral	Uncategorized
569	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | sandeep venkatachalam | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 16:33:04.442815+05:30	2026-08-06 16:33:11.431227+05:30	6	Neutral	Uncategorized
570	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | Harish S | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 16:33:11.431227+05:30	2026-08-06 16:33:22.44749+05:30	11	Neutral	Uncategorized
571	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | Harish S, sandeep venkatachalam, +1 | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 16:33:22.44749+05:30	2026-08-06 16:33:34.435789+05:30	11	Neutral	Uncategorized
572	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | Cloud-Team | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 16:33:34.435789+05:30	2026-08-06 16:36:27.43402+05:30	172	Neutral	Uncategorized
573	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Feed | LinkedIn - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 16:36:28.427611+05:30	2026-08-06 16:36:30.442807+05:30	2	Neutral	Uncategorized
574	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	New Incognito Tab - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 16:36:30.442807+05:30	2026-08-06 16:36:48.428617+05:30	17	Neutral	Uncategorized
575	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	small pig photos - Google Search - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 16:36:48.428617+05:30	2026-08-06 16:36:57.437292+05:30	9	Neutral	Uncategorized
576	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Feed | LinkedIn - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 16:36:57.437292+05:30	2026-08-06 16:36:59.435147+05:30	1	Neutral	Uncategorized
577	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | Cloud-Team | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 16:36:59.435147+05:30	2026-08-06 16:37:00.572738+05:30	1	Neutral	Uncategorized
578	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	OUTLOOK.EXE	Inbox - cloudsupport3@amvionlabs.com - Outlook	C:\\Program Files\\Microsoft Office\\root\\Office16\\OUTLOOK.EXE	2026-08-06 16:37:01.454507+05:30	2026-08-06 16:37:08.459783+05:30	7	Neutral	Uncategorized
579	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | Cloud-Team | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 16:37:09.443272+05:30	2026-08-06 16:37:14.437153+05:30	4	Neutral	Uncategorized
580	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | Rohan B (You) | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 16:37:14.437153+05:30	2026-08-06 16:37:16.430144+05:30	1	Neutral	Uncategorized
581	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	msedge.exe	Credentials - rohanb-6910 | Microsoft Learn and 2 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-06 16:37:16.430144+05:30	2026-08-06 16:37:50.432463+05:30	34	Neutral	Uncategorized
582	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | Rohan B (You) | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 16:37:50.432463+05:30	2026-08-06 16:37:54.597999+05:30	4	Neutral	Uncategorized
583	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	explorer.exe	Unknown Window	C:\\Windows\\explorer.exe	2026-08-06 16:37:54.597999+05:30	2026-08-06 16:37:56.43972+05:30	1	Neutral	Uncategorized
584	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Defender Plan 1 vs 2 - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 16:37:56.43972+05:30	2026-08-06 16:43:29.430438+05:30	332	Neutral	Uncategorized
585	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Defender Plan 1 vs 2 - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 16:45:11.437787+05:30	2026-08-06 16:45:14.44181+05:30	3	Neutral	Uncategorized
586	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	New Tab - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 16:45:14.44181+05:30	2026-08-06 16:45:19.483759+05:30	5	Neutral	Uncategorized
587	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	legend saravanan - Google Search - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 16:45:19.483759+05:30	2026-08-06 16:45:34.434198+05:30	14	Neutral	Uncategorized
588	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	The Legend review: An expressionless Saravanan leads a cringe-fest - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 16:45:35.433336+05:30	2026-08-06 16:45:40.432886+05:30	4	Neutral	Uncategorized
589	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	legend saravanan - Google Search - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 16:45:40.432886+05:30	2026-08-06 16:45:44.430382+05:30	3	Neutral	Uncategorized
590	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Defender Plan 1 vs 2 - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 16:45:44.430382+05:30	2026-08-06 16:45:46.429048+05:30	1	Neutral	Uncategorized
591	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ShellExperienceHost.exe	Notification Center	C:\\Windows\\SystemApps\\ShellExperienceHost_cw5n1h2txyewy\\ShellExperienceHost.exe	2026-08-06 16:45:46.429048+05:30	2026-08-06 16:46:08.438626+05:30	22	Neutral	Uncategorized
592	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	explorer.exe	Unknown Window	C:\\Windows\\explorer.exe	2026-08-06 16:46:08.438626+05:30	2026-08-06 16:46:10.807699+05:30	2	Neutral	Uncategorized
593	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ShellExperienceHost.exe	Quick settings	C:\\Windows\\SystemApps\\ShellExperienceHost_cw5n1h2txyewy\\ShellExperienceHost.exe	2026-08-06 16:46:11.441569+05:30	2026-08-06 16:49:38.433584+05:30	206	Neutral	Uncategorized
594	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	New Tab - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 16:49:38.433584+05:30	2026-08-06 16:49:40.429417+05:30	1	Neutral	Uncategorized
595	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	legend saravanan - Google Search - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 16:49:40.429417+05:30	2026-08-06 16:49:42.44217+05:30	2	Neutral	Uncategorized
596	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	New Tab - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 16:49:42.44217+05:30	2026-08-06 16:51:42.441169+05:30	119	Neutral	Uncategorized
597	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	defender plan 1 vs plan 2 comparisonfor cloud - Google Search - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 16:51:42.441169+05:30	2026-08-06 16:51:46.428192+05:30	3	Neutral	Uncategorized
599	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	defender plan 1 vs plan 2 comparisonfor cloud - Google Search - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 16:51:56.42798+05:30	2026-08-06 16:51:57.440099+05:30	1	Neutral	Uncategorized
600	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	New Tab - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 16:51:57.440099+05:30	2026-08-06 16:52:00.427992+05:30	2	Neutral	Uncategorized
601	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	rohan - Google Search - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 16:52:00.427992+05:30	2026-08-06 16:52:01.432489+05:30	1	Neutral	Uncategorized
602	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	defender plan 1 vs plan 2 comparisonfor cloud - Google Search - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 16:52:01.432489+05:30	2026-08-06 16:52:04.459056+05:30	3	Neutral	Uncategorized
603	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | Rohan B (You) | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 16:52:04.459056+05:30	2026-08-06 16:52:06.461558+05:30	2	Neutral	Uncategorized
604	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | Cloud-Team | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 16:52:06.461558+05:30	2026-08-06 16:53:08.429578+05:30	61	Neutral	Uncategorized
605	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | Rohan B (You) | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 16:53:08.429578+05:30	2026-08-06 16:53:13.428532+05:30	4	Neutral	Uncategorized
606	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | sandeep venkatachalam | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 16:53:13.428532+05:30	2026-08-06 16:53:15.444036+05:30	2	Neutral	Uncategorized
607	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | Cloud-Team | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 16:53:15.444036+05:30	2026-08-06 16:53:17.433086+05:30	1	Neutral	Uncategorized
608	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | sandeep venkatachalam | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 16:53:17.433086+05:30	2026-08-06 16:53:26.431558+05:30	8	Neutral	Uncategorized
609	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | Cloud-Team | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 16:53:26.431558+05:30	2026-08-06 16:53:28.43384+05:30	2	Neutral	Uncategorized
610	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | sandeep venkatachalam | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 16:53:28.43384+05:30	2026-08-06 16:53:33.440417+05:30	5	Neutral	Uncategorized
611	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | K, Natarajan | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 16:53:34.440232+05:30	2026-08-06 16:53:36.439744+05:30	1	Neutral	Uncategorized
612	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | Cloud-Team | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 16:53:36.439744+05:30	2026-08-06 16:53:41.437932+05:30	4	Neutral	Uncategorized
613	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | sandeep venkatachalam | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 16:53:41.437932+05:30	2026-08-06 16:53:43.44108+05:30	2	Neutral	Uncategorized
614	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | Harish S | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 16:53:43.44108+05:30	2026-08-06 16:53:45.432703+05:30	1	Neutral	Uncategorized
615	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | K, Natarajan | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 16:53:45.432703+05:30	2026-08-06 16:53:47.430737+05:30	1	Neutral	Uncategorized
616	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | Cloud-Team | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 16:53:47.430737+05:30	2026-08-06 16:54:10.441224+05:30	23	Neutral	Uncategorized
617	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ShellExperienceHost.exe	Notification Center	C:\\Windows\\SystemApps\\ShellExperienceHost_cw5n1h2txyewy\\ShellExperienceHost.exe	2026-08-06 16:54:11.440652+05:30	2026-08-06 16:54:43.433487+05:30	31	Neutral	Uncategorized
618	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | sandeep venkatachalam | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 16:54:43.433487+05:30	2026-08-06 16:54:50.447204+05:30	7	Neutral	Uncategorized
619	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	explorer.exe	Unknown Window	C:\\Windows\\explorer.exe	2026-08-06 16:54:50.447204+05:30	2026-08-06 16:54:53.446333+05:30	2	Neutral	Uncategorized
620	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	defender plan 1 vs plan 2 comparisonfor cloud - Google Search - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 16:54:53.446333+05:30	2026-08-06 16:54:55.429244+05:30	1	Neutral	Uncategorized
621	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	New Tab - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 16:54:55.429244+05:30	2026-08-06 16:55:31.44278+05:30	36	Neutral	Uncategorized
622	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	gokarna tourist places - Google Search - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 16:55:31.44278+05:30	2026-08-06 16:55:46.431129+05:30	14	Neutral	Uncategorized
623	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	New Tab - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 16:55:46.431129+05:30	2026-08-06 16:55:48.43076+05:30	1	Neutral	Uncategorized
624	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Google Maps - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 16:55:48.43076+05:30	2026-08-06 16:56:11.438813+05:30	23	Neutral	Uncategorized
625	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Chennai, Tamil Nadu to Gokarna, Karnataka - Google Maps - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 16:56:11.438813+05:30	2026-08-06 16:56:25.429698+05:30	13	Neutral	Uncategorized
626	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Honnavar ಹೊನ್ನಾವರ - Google Maps - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 16:56:25.429698+05:30	2026-08-06 16:56:26.439438+05:30	1	Neutral	Uncategorized
627	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Honnavar - Google Maps - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 16:56:26.439438+05:30	2026-08-06 16:56:30.43762+05:30	3	Neutral	Uncategorized
628	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Honnavar, Karnataka - Google Maps - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 16:56:30.43762+05:30	2026-08-06 16:56:37.437803+05:30	7	Neutral	Uncategorized
629	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Honnavar - Google Maps - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 16:56:37.437803+05:30	2026-08-06 16:57:08.433321+05:30	30	Neutral	Uncategorized
630	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Honnavar, Karnataka - Google Maps - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 16:57:08.433321+05:30	2026-08-06 16:57:11.445007+05:30	3	Neutral	Uncategorized
631	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Honnavar - Google Maps - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 16:57:11.445007+05:30	2026-08-06 16:57:27.437568+05:30	15	Neutral	Uncategorized
632	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	New Tab - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 16:57:27.437568+05:30	2026-08-06 16:57:43.444939+05:30	16	Neutral	Uncategorized
633	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	indigo flight booking - Google Search - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 16:57:43.444939+05:30	2026-08-06 16:57:45.435837+05:30	1	Neutral	Uncategorized
634	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Flight Booking, Cheap Flights, Flight Ticket Booking at Lowest Airfare | IndiGo - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 16:57:45.435837+05:30	2026-08-06 16:58:27.430531+05:30	41	Neutral	Uncategorized
635	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Flight Select - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 16:58:27.430531+05:30	2026-08-06 17:00:09.449839+05:30	102	Neutral	Uncategorized
636	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Flight Booking, Cheap Flights, Flight Ticket Booking at Lowest Airfare | IndiGo - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 17:00:09.449839+05:30	2026-08-06 17:00:35.431728+05:30	25	Neutral	Uncategorized
637	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Flight Select - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 17:00:35.431728+05:30	2026-08-06 17:01:57.434454+05:30	82	Neutral	Uncategorized
638	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Honnavar - Google Maps - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 17:01:57.434454+05:30	2026-08-06 17:02:02.434219+05:30	4	Neutral	Uncategorized
639	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Honnavar, Karnataka - Google Maps - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 17:02:02.434219+05:30	2026-08-06 17:02:05.443831+05:30	3	Neutral	Uncategorized
640	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Honnavar - Google Maps - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 17:02:05.443831+05:30	2026-08-06 17:02:07.443945+05:30	2	Neutral	Uncategorized
641	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	gokarna tourist places - Google Search - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 17:02:07.443945+05:30	2026-08-06 17:02:32.486919+05:30	25	Neutral	Uncategorized
642	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	best tourist places in india - Google Search - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 17:02:32.486919+05:30	2026-08-06 17:02:37.440961+05:30	4	Neutral	Uncategorized
643	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | sandeep venkatachalam | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 17:02:37.440961+05:30	2026-08-06 17:03:44.439638+05:30	66	Neutral	Uncategorized
644	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | Cloud-Team | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 17:03:44.439638+05:30	2026-08-06 17:04:52.453752+05:30	68	Neutral	Uncategorized
645	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Claiming Health Insurance - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 17:04:54.435978+05:30	2026-08-06 17:04:55.448784+05:30	1	Neutral	Uncategorized
646	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Claiming Health Insurance - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 17:04:56.429688+05:30	2026-08-06 17:04:57.436763+05:30	1	Neutral	Uncategorized
647	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Inbox (163) - rohan021218@gmail.com - Gmail - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 17:04:57.436763+05:30	2026-08-06 17:05:00.444466+05:30	3	Neutral	Uncategorized
648	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Claiming Health Insurance - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 17:05:02.439087+05:30	2026-08-06 17:05:05.430537+05:30	2	Neutral	Uncategorized
649	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | Cloud-Team | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 17:05:05.430537+05:30	2026-08-06 17:05:06.439345+05:30	1	Neutral	Uncategorized
650	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Claiming Health Insurance - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 17:05:06.439345+05:30	2026-08-06 17:05:11.430569+05:30	4	Neutral	Uncategorized
651	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	New Tab - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 17:05:11.430569+05:30	2026-08-06 17:05:44.43717+05:30	33	Neutral	Uncategorized
652	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | Cloud-Team | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 17:05:44.43717+05:30	2026-08-06 17:05:46.472573+05:30	2	Neutral	Uncategorized
653	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | Harish S | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 17:05:46.472573+05:30	2026-08-06 17:05:51.054618+05:30	4	Neutral	Uncategorized
654	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ShellExperienceHost.exe	Quick settings	C:\\Windows\\SystemApps\\ShellExperienceHost_cw5n1h2txyewy\\ShellExperienceHost.exe	2026-08-06 17:05:52.433836+05:30	2026-08-06 17:05:54.433962+05:30	2	Neutral	Uncategorized
655	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 17:05:54.433962+05:30	2026-08-06 17:05:57.434946+05:30	3	Neutral	Uncategorized
656	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Harish S | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 17:05:57.434946+05:30	2026-08-06 17:06:45.467246+05:30	48	Neutral	Uncategorized
657	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | Harish S | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 17:06:45.467246+05:30	2026-08-06 17:07:04.601564+05:30	19	Neutral	Uncategorized
658	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 17:07:04.601564+05:30	2026-08-06 17:07:08.449263+05:30	3	Neutral	Uncategorized
659	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Harish S | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 17:07:08.449263+05:30	2026-08-06 17:07:10.433145+05:30	1	Neutral	Uncategorized
660	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | Harish S | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 17:07:10.433145+05:30	2026-08-06 17:07:21.441004+05:30	11	Neutral	Uncategorized
661	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | Harish S | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 17:07:22.435318+05:30	2026-08-06 17:07:26.431511+05:30	3	Neutral	Uncategorized
662	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | sandeep venkatachalam | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 17:07:26.431511+05:30	2026-08-06 17:07:27.495605+05:30	1	Neutral	Uncategorized
663	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | Harish S | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 17:07:27.495605+05:30	2026-08-06 17:07:29.438997+05:30	1	Neutral	Uncategorized
664	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | sandeep venkatachalam | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 17:07:29.438997+05:30	2026-08-06 17:07:32.443101+05:30	3	Neutral	Uncategorized
665	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	OUTLOOK.EXE	Inbox - cloudsupport3@amvionlabs.com - Outlook	C:\\Program Files\\Microsoft Office\\root\\Office16\\OUTLOOK.EXE	2026-08-06 17:07:32.443101+05:30	2026-08-06 17:07:37.480835+05:30	5	Neutral	Uncategorized
666	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	OUTLOOK.EXE	Outlook Send/Receive Progress	C:\\Program Files\\Microsoft Office\\root\\Office16\\OUTLOOK.EXE	2026-08-06 17:07:37.480835+05:30	2026-08-06 17:07:39.436989+05:30	1	Neutral	Uncategorized
667	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	OUTLOOK.EXE	Inbox - cloudsupport3@amvionlabs.com - Outlook	C:\\Program Files\\Microsoft Office\\root\\Office16\\OUTLOOK.EXE	2026-08-06 17:07:39.436989+05:30	2026-08-06 17:08:53.433757+05:30	73	Neutral	Uncategorized
668	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	explorer.exe	Task Switching	C:\\Windows\\explorer.exe	2026-08-06 17:08:54.432312+05:30	2026-08-06 17:08:56.437159+05:30	2	Neutral	Uncategorized
670	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	latest android version - Google Search - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 17:09:02.438364+05:30	2026-08-06 17:09:06.44407+05:30	4	Neutral	Uncategorized
671	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Android 17 has new features for productivity, gaming and security - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 17:09:07.42796+05:30	2026-08-06 17:09:21.445471+05:30	14	Neutral	Uncategorized
672	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Claiming Health Insurance - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 17:09:21.445471+05:30	2026-08-06 17:09:23.438808+05:30	1	Neutral	Uncategorized
673	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	New Tab - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 17:09:23.438808+05:30	2026-08-06 17:09:24.454586+05:30	1	Neutral	Uncategorized
674	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Inbox (163) - rohan021218@gmail.com - Gmail - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 17:09:24.454586+05:30	2026-08-06 17:09:27.435966+05:30	2	Neutral	Uncategorized
675	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Cost calculator - Microsoft Azure - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 17:09:27.435966+05:30	2026-08-06 17:09:29.434522+05:30	1	Neutral	Uncategorized
676	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Cost calculator - Microsoft Azure - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 17:09:30.430792+05:30	2026-08-06 17:09:31.437411+05:30	1	Neutral	Uncategorized
677	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Inbox (163) - rohan021218@gmail.com - Gmail - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 17:09:31.437411+05:30	2026-08-06 17:09:34.429103+05:30	2	Neutral	Uncategorized
678	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	New Tab - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 17:09:34.429103+05:30	2026-08-06 17:11:37.462661+05:30	123	Neutral	Uncategorized
679	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	LockApp.exe	Windows Default Lock Screen	C:\\Windows\\SystemApps\\Microsoft.LockApp_cw5n1h2txyewy\\LockApp.exe	2026-08-06 17:11:37.462661+05:30	2026-08-06 17:16:36.433679+05:30	298	Neutral	Uncategorized
680	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	LockApp.exe	Windows Default Lock Screen	C:\\Windows\\SystemApps\\Microsoft.LockApp_cw5n1h2txyewy\\LockApp.exe	2026-08-06 17:25:57.430082+05:30	2026-08-06 17:25:58.446304+05:30	1	Neutral	Uncategorized
681	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	explorer.exe	UnlockingWindow	C:\\Windows\\explorer.exe	2026-08-06 17:26:23.572684+05:30	2026-08-06 17:26:25.491748+05:30	1	Neutral	Uncategorized
682	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Inbox (163) - rohan021218@gmail.com - Gmail - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 17:26:25.491748+05:30	2026-08-06 17:26:27.430053+05:30	1	Neutral	Uncategorized
683	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Cost calculator - Microsoft Azure - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 17:26:27.430053+05:30	2026-08-06 17:26:29.433978+05:30	2	Neutral	Uncategorized
684	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	explorer.exe	Unknown Window	C:\\Windows\\explorer.exe	2026-08-06 17:26:29.433978+05:30	2026-08-06 17:26:30.465556+05:30	1	Neutral	Uncategorized
685	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	OUTLOOK.EXE	Inbox - cloudsupport3@amvionlabs.com - Outlook	C:\\Program Files\\Microsoft Office\\root\\Office16\\OUTLOOK.EXE	2026-08-06 17:26:30.465556+05:30	2026-08-06 17:26:32.435404+05:30	1	Neutral	Uncategorized
686	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	OUTLOOK.EXE	Outlook Send/Receive Progress	C:\\Program Files\\Microsoft Office\\root\\Office16\\OUTLOOK.EXE	2026-08-06 17:26:32.435404+05:30	2026-08-06 17:26:34.435172+05:30	1	Neutral	Uncategorized
687	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	OUTLOOK.EXE	Inbox - cloudsupport3@amvionlabs.com - Outlook	C:\\Program Files\\Microsoft Office\\root\\Office16\\OUTLOOK.EXE	2026-08-06 17:26:34.435172+05:30	2026-08-06 17:27:35.440014+05:30	61	Neutral	Uncategorized
688	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	New Tab - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 17:27:37.430367+05:30	2026-08-06 17:27:39.437703+05:30	2	Neutral	Uncategorized
689	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	IRCTC – Official Indian Railway Catering & Tourism Corporation Portal - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 17:27:40.429208+05:30	2026-08-06 17:30:42.435722+05:30	182	Neutral	Uncategorized
690	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	New Private Tab - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 17:30:42.435722+05:30	2026-08-06 17:30:49.436715+05:30	7	Neutral	Uncategorized
691	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	gokarana railay station - Brave Search - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 17:30:50.429957+05:30	2026-08-06 17:30:58.430551+05:30	8	Neutral	Uncategorized
692	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Welcome to Indian Railway Passenger Reservation Enquiry - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 17:30:58.430551+05:30	2026-08-06 17:30:59.444524+05:30	1	Neutral	Uncategorized
693	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	gokarana railay station - Brave Search - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 17:30:59.444524+05:30	2026-08-06 17:31:01.437542+05:30	1	Neutral	Uncategorized
694	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	IRCTC – Official Indian Railway Catering & Tourism Corporation Portal - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 17:31:01.437542+05:30	2026-08-06 17:31:05.427758+05:30	3	Neutral	Uncategorized
695	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	gokarana railay station - Brave Search - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 17:31:05.427758+05:30	2026-08-06 17:31:07.432587+05:30	2	Neutral	Uncategorized
696	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	IRCTC – Official Indian Railway Catering & Tourism Corporation Portal - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 17:31:07.432587+05:30	2026-08-06 17:34:21.442332+05:30	194	Neutral	Uncategorized
697	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Welcome to Indian Railway Passenger Reservation Enquiry - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 17:34:21.442332+05:30	2026-08-06 17:34:22.542235+05:30	1	Neutral	Uncategorized
698	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	gokarana railay station - Brave Search - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 17:34:22.542235+05:30	2026-08-06 17:34:39.437908+05:30	16	Neutral	Uncategorized
699	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Gokarna Road railway station Tickets - Ask Brave - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 17:34:39.437908+05:30	2026-08-06 17:35:20.429168+05:30	40	Neutral	Uncategorized
700	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Welcome to Indian Railway Passenger Reservation Enquiry - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 17:35:20.429168+05:30	2026-08-06 17:35:40.43647+05:30	20	Neutral	Uncategorized
701	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	SAMPAT - TMS - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 17:35:40.43647+05:30	2026-08-06 17:35:54.435813+05:30	13	Neutral	Uncategorized
702	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ShellExperienceHost.exe	Notification Center	C:\\Windows\\SystemApps\\ShellExperienceHost_cw5n1h2txyewy\\ShellExperienceHost.exe	2026-08-06 17:35:54.435813+05:30	2026-08-06 17:36:07.480577+05:30	13	Neutral	Uncategorized
703	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	OUTLOOK.EXE	Inbox - cloudsupport3@amvionlabs.com - Outlook	C:\\Program Files\\Microsoft Office\\root\\Office16\\OUTLOOK.EXE	2026-08-06 17:36:07.480577+05:30	2026-08-06 17:41:16.431949+05:30	308	Neutral	Uncategorized
704	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	OUTLOOK.EXE	Inbox - cloudsupport3@amvionlabs.com - Outlook	C:\\Program Files\\Microsoft Office\\root\\Office16\\OUTLOOK.EXE	2026-08-06 17:47:25.439256+05:30	2026-08-06 17:47:43.427954+05:30	17	Neutral	Uncategorized
705	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	OUTLOOK.EXE	Outlook Send/Receive Progress	C:\\Program Files\\Microsoft Office\\root\\Office16\\OUTLOOK.EXE	2026-08-06 17:47:43.427954+05:30	2026-08-06 17:47:44.436204+05:30	1	Neutral	Uncategorized
706	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	OUTLOOK.EXE	Inbox - cloudsupport3@amvionlabs.com - Outlook	C:\\Program Files\\Microsoft Office\\root\\Office16\\OUTLOOK.EXE	2026-08-06 17:47:44.436204+05:30	2026-08-06 17:47:45.439098+05:30	1	Neutral	Uncategorized
707	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	OUTLOOK.EXE	Inbox - cloudsupport3@amvionlabs.com - Outlook	C:\\Program Files\\Microsoft Office\\root\\Office16\\OUTLOOK.EXE	2026-08-06 17:47:46.432688+05:30	2026-08-06 17:47:54.441933+05:30	8	Neutral	Uncategorized
708	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	OUTLOOK.EXE	Inbox - cloudsupport3@amvionlabs.com - Outlook	C:\\Program Files\\Microsoft Office\\root\\Office16\\OUTLOOK.EXE	2026-08-06 17:47:55.441184+05:30	2026-08-06 17:47:57.439527+05:30	1	Neutral	Uncategorized
709	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	OUTLOOK.EXE	Unknown Window	C:\\Program Files\\Microsoft Office\\root\\Office16\\OUTLOOK.EXE	2026-08-06 17:47:57.439527+05:30	2026-08-06 17:47:58.445151+05:30	1	Neutral	Uncategorized
710	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	OUTLOOK.EXE	Inbox - cloudsupport3@amvionlabs.com - Outlook	C:\\Program Files\\Microsoft Office\\root\\Office16\\OUTLOOK.EXE	2026-08-06 17:47:58.445151+05:30	2026-08-06 17:51:56.434839+05:30	237	Neutral	Uncategorized
711	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	OUTLOOK.EXE	Unknown Window	C:\\Program Files\\Microsoft Office\\root\\Office16\\OUTLOOK.EXE	2026-08-06 17:51:56.434839+05:30	2026-08-06 17:52:03.434668+05:30	6	Neutral	Uncategorized
712	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	OUTLOOK.EXE	Inbox - cloudsupport3@amvionlabs.com - Outlook	C:\\Program Files\\Microsoft Office\\root\\Office16\\OUTLOOK.EXE	2026-08-06 17:52:03.434668+05:30	2026-08-06 17:52:08.439828+05:30	5	Neutral	Uncategorized
713	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	OUTLOOK.EXE	Unknown Window	C:\\Program Files\\Microsoft Office\\root\\Office16\\OUTLOOK.EXE	2026-08-06 17:52:08.439828+05:30	2026-08-06 17:52:09.451093+05:30	1	Neutral	Uncategorized
714	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	OUTLOOK.EXE	Inbox - cloudsupport3@amvionlabs.com - Outlook	C:\\Program Files\\Microsoft Office\\root\\Office16\\OUTLOOK.EXE	2026-08-06 17:52:09.451093+05:30	2026-08-06 17:52:12.436509+05:30	2	Neutral	Uncategorized
715	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	OUTLOOK.EXE	Inbox - cloudsupport3@amvionlabs.com - Outlook	C:\\Program Files\\Microsoft Office\\root\\Office16\\OUTLOOK.EXE	2026-08-06 17:52:13.433644+05:30	2026-08-06 17:54:17.431942+05:30	123	Neutral	Uncategorized
716	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	explorer.exe	Unknown Window	C:\\Windows\\explorer.exe	2026-08-06 17:54:17.431942+05:30	2026-08-06 17:54:18.521307+05:30	1	Neutral	Uncategorized
717	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | sandeep venkatachalam | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 17:54:18.521307+05:30	2026-08-06 17:54:21.428372+05:30	2	Neutral	Uncategorized
718	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	ms-teams.exe	Chat | Cloud-Team | Microsoft Teams	C:\\Program Files\\WindowsApps\\MSTeams_26183.1903.4892.4448_x64__8wekyb3d8bbwe\\ms-teams.exe	2026-08-06 17:54:21.428372+05:30	2026-08-06 17:54:23.55583+05:30	2	Neutral	Uncategorized
719	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	OUTLOOK.EXE	Inbox - cloudsupport3@amvionlabs.com - Outlook	C:\\Program Files\\Microsoft Office\\root\\Office16\\OUTLOOK.EXE	2026-08-06 17:54:23.55583+05:30	2026-08-06 17:54:28.434844+05:30	4	Neutral	Uncategorized
720	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	IRCTC – Official Indian Railway Catering & Tourism Corporation Portal - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 17:54:29.428839+05:30	2026-08-06 17:54:30.430229+05:30	1	Neutral	Uncategorized
721	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Welcome to Indian Railway Passenger Reservation Enquiry - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 17:54:30.430229+05:30	2026-08-06 17:54:32.441574+05:30	2	Neutral	Uncategorized
722	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	SAMPAT - TMS - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 17:54:32.441574+05:30	2026-08-06 17:54:36.441262+05:30	3	Neutral	Uncategorized
723	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	New Tab - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 17:54:36.441262+05:30	2026-08-06 17:54:38.437992+05:30	1	Neutral	Uncategorized
724	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Claiming Health Insurance - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 17:54:40.427878+05:30	2026-08-06 17:55:37.436527+05:30	57	Neutral	Uncategorized
725	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Inbox (163) - rohan021218@gmail.com - Gmail - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 17:55:37.436527+05:30	2026-08-06 17:55:39.429977+05:30	1	Neutral	Uncategorized
726	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Claiming Health Insurance - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 17:55:39.429977+05:30	2026-08-06 17:56:04.436499+05:30	25	Neutral	Uncategorized
727	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	az vm | Microsoft Learn - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 17:56:04.436499+05:30	2026-08-06 17:56:10.432368+05:30	5	Neutral	Uncategorized
728	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Cost calculator - Microsoft Azure - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 17:56:10.432368+05:30	2026-08-06 17:56:18.441427+05:30	8	Neutral	Uncategorized
729	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Environment settings - Microsoft Azure - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 17:56:18.441427+05:30	2026-08-06 17:56:21.436092+05:30	2	Neutral	Uncategorized
730	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Compute infrastructure - Microsoft Azure - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 17:56:21.436092+05:30	2026-08-06 17:56:27.43046+05:30	5	Neutral	Uncategorized
731	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	msedge.exe	Credentials - rohanb-6910 | Microsoft Learn and 2 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-06 17:56:27.43046+05:30	2026-08-06 17:57:07.544976+05:30	40	Neutral	Uncategorized
732	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	msedge.exe	Login and 2 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-06 17:57:07.544976+05:30	2026-08-06 17:57:23.442779+05:30	15	Neutral	Uncategorized
747	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	SAMPAT - TMS - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 17:59:35.43348+05:30	2026-08-06 18:01:18.447037+05:30	103	Neutral	Uncategorized
748	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	explorer.exe	Unknown Window	C:\\Windows\\explorer.exe	2026-08-06 18:01:19.433698+05:30	2026-08-06 18:01:20.434475+05:30	1	Neutral	Uncategorized
749	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	LockApp.exe	Windows Default Lock Screen	C:\\Windows\\SystemApps\\Microsoft.LockApp_cw5n1h2txyewy\\LockApp.exe	2026-08-06 18:01:21.455672+05:30	2026-08-06 18:06:51.434255+05:30	329	Neutral	Uncategorized
733	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	msedge.exe	greytHR and 2 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-06 17:57:23.442779+05:30	2026-08-06 17:57:48.900167+05:30	25	Neutral	Uncategorized
734	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	msedge.exe	PROD-SITE - Microsoft Azure and 2 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-06 17:57:48.900167+05:30	2026-08-06 17:57:53.364015+05:30	4	Neutral	Uncategorized
735	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	msedge.exe	Credentials - RohanB-6910 | Microsoft Learn and 2 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-06 17:57:53.364015+05:30	2026-08-06 17:57:54.430282+05:30	1	Neutral	Uncategorized
736	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	Compute infrastructure - Microsoft Azure - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 17:57:54.430282+05:30	2026-08-06 17:57:55.437175+05:30	1	Neutral	Uncategorized
737	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	chrome.exe	best tourist places in india - Google Search - Google Chrome	C:\\Program Files\\Google\\Chrome\\Application\\chrome.exe	2026-08-06 17:57:55.437175+05:30	2026-08-06 17:57:56.441657+05:30	1	Neutral	Uncategorized
738	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	explorer.exe	Unknown Window	C:\\Windows\\explorer.exe	2026-08-06 17:57:56.441657+05:30	2026-08-06 17:58:00.440947+05:30	3	Neutral	Uncategorized
739	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	OUTLOOK.EXE	Inbox - cloudsupport3@amvionlabs.com - Outlook	C:\\Program Files\\Microsoft Office\\root\\Office16\\OUTLOOK.EXE	2026-08-06 17:58:00.440947+05:30	2026-08-06 17:58:34.430517+05:30	33	Neutral	Uncategorized
740	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	OUTLOOK.EXE	Unknown Window	C:\\Program Files\\Microsoft Office\\root\\Office16\\OUTLOOK.EXE	2026-08-06 17:58:34.430517+05:30	2026-08-06 17:58:35.430854+05:30	1	Neutral	Uncategorized
741	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	OUTLOOK.EXE	Inbox - cloudsupport3@amvionlabs.com - Outlook	C:\\Program Files\\Microsoft Office\\root\\Office16\\OUTLOOK.EXE	2026-08-06 17:58:35.430854+05:30	2026-08-06 17:58:59.441144+05:30	24	Neutral	Uncategorized
742	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	OUTLOOK.EXE	Unknown Window	C:\\Program Files\\Microsoft Office\\root\\Office16\\OUTLOOK.EXE	2026-08-06 17:59:01.436177+05:30	2026-08-06 17:59:02.436854+05:30	1	Neutral	Uncategorized
743	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	OUTLOOK.EXE	Inbox - cloudsupport3@amvionlabs.com - Outlook	C:\\Program Files\\Microsoft Office\\root\\Office16\\OUTLOOK.EXE	2026-08-06 17:59:02.436854+05:30	2026-08-06 17:59:16.439492+05:30	14	Neutral	Uncategorized
744	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	SAMPAT - TMS - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 17:59:16.439492+05:30	2026-08-06 17:59:19.428262+05:30	2	Neutral	Uncategorized
745	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	Welcome to Indian Railway Passenger Reservation Enquiry - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 17:59:19.428262+05:30	2026-08-06 17:59:33.428387+05:30	14	Neutral	Uncategorized
746	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	brave.exe	IRCTC – Official Indian Railway Catering & Tourism Corporation Portal - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-06 17:59:33.428387+05:30	2026-08-06 17:59:35.43348+05:30	2	Neutral	Uncategorized
782	f48c33d7-1444-4790-bb55-d7c3f93ce4af	Administrator	Antigravity IDE.exe	ems - Antigravity IDE - walkthrough.md (Working Tree) (walkthrough.md) [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Antigravity IDE\\Antigravity IDE.exe	2026-08-07 10:10:27.899406+05:30	2026-08-07 10:10:35.89252+05:30	7	Neutral	Uncategorized
783	f48c33d7-1444-4790-bb55-d7c3f93ce4af	Administrator	WindowsTerminal.exe	Administrator: Command Prompt - uvicorn  app.main:app --host 0.0.0.0 --port 8000 --reload	C:\\Program Files\\WindowsApps\\Microsoft.WindowsTerminal_1.24.11911.0_x64__8wekyb3d8bbwe\\WindowsTerminal.exe	2026-08-07 10:10:35.89252+05:30	2026-08-07 10:10:36.898689+05:30	1	Neutral	Uncategorized
784	f48c33d7-1444-4790-bb55-d7c3f93ce4af	Administrator	brave.exe	EMP Console - Employee Monitoring Platform - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-07 10:10:37.891232+05:30	2026-08-07 10:10:41.893756+05:30	4	Neutral	Uncategorized
785	f48c33d7-1444-4790-bb55-d7c3f93ce4af	Administrator	Antigravity IDE.exe	ems - Antigravity IDE - walkthrough.md (Working Tree) (walkthrough.md) [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Antigravity IDE\\Antigravity IDE.exe	2026-08-07 10:10:42.892905+05:30	2026-08-07 10:11:04.892149+05:30	21	Neutral	Uncategorized
786	f48c33d7-1444-4790-bb55-d7c3f93ce4af	Administrator	WindowsTerminal.exe	Administrator: Command Prompt - uvicorn  app.main:app --host 0.0.0.0 --port 8000 --reload	C:\\Program Files\\WindowsApps\\Microsoft.WindowsTerminal_1.24.11911.0_x64__8wekyb3d8bbwe\\WindowsTerminal.exe	2026-08-07 10:11:04.892149+05:30	2026-08-07 10:11:05.903421+05:30	1	Neutral	Uncategorized
787	f48c33d7-1444-4790-bb55-d7c3f93ce4af	Administrator	WindowsTerminal.exe	Administrator: Command Prompt - uvicorn  app.main:app --host 0.0.0.0 --port 8000 --reload	C:\\Program Files\\WindowsApps\\Microsoft.WindowsTerminal_1.24.11911.0_x64__8wekyb3d8bbwe\\WindowsTerminal.exe	2026-08-07 10:11:06.897783+05:30	2026-08-07 10:11:12.899705+05:30	6	Neutral	Uncategorized
788	f48c33d7-1444-4790-bb55-d7c3f93ce4af	Administrator	brave.exe	EMP Console - Employee Monitoring Platform - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-07 10:11:12.899705+05:30	2026-08-07 10:11:27.894074+05:30	14	Neutral	Uncategorized
789	f48c33d7-1444-4790-bb55-d7c3f93ce4af	Administrator	WindowsTerminal.exe	Administrator: Command Prompt - uvicorn  app.main:app --host 0.0.0.0 --port 8000 --reload	C:\\Program Files\\WindowsApps\\Microsoft.WindowsTerminal_1.24.11911.0_x64__8wekyb3d8bbwe\\WindowsTerminal.exe	2026-08-07 10:11:27.894074+05:30	2026-08-07 10:11:32.892117+05:30	4	Neutral	Uncategorized
790	f48c33d7-1444-4790-bb55-d7c3f93ce4af	Administrator	brave.exe	EMP Console - Employee Monitoring Platform - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-07 10:11:32.892117+05:30	2026-08-07 10:12:21.899023+05:30	49	Neutral	Uncategorized
791	f48c33d7-1444-4790-bb55-d7c3f93ce4af	Administrator	WindowsTerminal.exe	Administrator: Command Prompt - uvicorn  app.main:app --host 0.0.0.0 --port 8000 --reload	C:\\Program Files\\WindowsApps\\Microsoft.WindowsTerminal_1.24.11911.0_x64__8wekyb3d8bbwe\\WindowsTerminal.exe	2026-08-07 10:12:21.899023+05:30	2026-08-07 10:12:26.893354+05:30	4	Neutral	Uncategorized
792	f48c33d7-1444-4790-bb55-d7c3f93ce4af	Administrator	brave.exe	EMP Console - Employee Monitoring Platform - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-07 10:12:26.893354+05:30	2026-08-07 10:12:27.894486+05:30	1	Neutral	Uncategorized
793	f48c33d7-1444-4790-bb55-d7c3f93ce4af	Administrator	WindowsTerminal.exe	Administrator: Command Prompt - uvicorn  app.main:app --host 0.0.0.0 --port 8000 --reload	C:\\Program Files\\WindowsApps\\Microsoft.WindowsTerminal_1.24.11911.0_x64__8wekyb3d8bbwe\\WindowsTerminal.exe	2026-08-07 10:12:27.894486+05:30	2026-08-07 10:12:40.903502+05:30	13	Neutral	Uncategorized
794	f48c33d7-1444-4790-bb55-d7c3f93ce4af	Administrator	brave.exe	EMP Console - Employee Monitoring Platform - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-07 10:12:40.903502+05:30	2026-08-07 10:13:38.905293+05:30	58	Neutral	Uncategorized
795	f48c33d7-1444-4790-bb55-d7c3f93ce4af	Administrator	WindowsTerminal.exe	Administrator: Command Prompt - uvicorn  app.main:app --host 0.0.0.0 --port 8000 --reload	C:\\Program Files\\WindowsApps\\Microsoft.WindowsTerminal_1.24.11911.0_x64__8wekyb3d8bbwe\\WindowsTerminal.exe	2026-08-07 10:13:38.905293+05:30	2026-08-07 10:13:40.894318+05:30	1	Neutral	Uncategorized
796	f48c33d7-1444-4790-bb55-d7c3f93ce4af	Administrator	brave.exe	EMP Console - Employee Monitoring Platform - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-07 10:13:40.894318+05:30	2026-08-07 10:17:12.892318+05:30	211	Neutral	Uncategorized
797	f48c33d7-1444-4790-bb55-d7c3f93ce4af	Administrator	explorer.exe	Task Switching	C:\\Windows\\explorer.exe	2026-08-07 10:17:12.892318+05:30	2026-08-07 10:17:14.897214+05:30	2	Neutral	Uncategorized
798	f48c33d7-1444-4790-bb55-d7c3f93ce4af	Administrator	Antigravity IDE.exe	ems - Antigravity IDE - walkthrough.md (Working Tree) (walkthrough.md) [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Antigravity IDE\\Antigravity IDE.exe	2026-08-07 10:17:18.890266+05:30	2026-08-07 10:18:49.902413+05:30	91	Neutral	Uncategorized
799	f48c33d7-1444-4790-bb55-d7c3f93ce4af	Administrator	brave.exe	EMP Console - Employee Monitoring Platform - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-07 10:18:49.902413+05:30	2026-08-07 10:19:03.894954+05:30	13	Neutral	Uncategorized
800	f48c33d7-1444-4790-bb55-d7c3f93ce4af	Administrator	Antigravity IDE.exe	ems - Antigravity IDE - walkthrough.md (Working Tree) (walkthrough.md) [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Antigravity IDE\\Antigravity IDE.exe	2026-08-07 10:19:03.894954+05:30	2026-08-07 10:21:46.902821+05:30	163	Neutral	Uncategorized
801	f48c33d7-1444-4790-bb55-d7c3f93ce4af	Administrator	explorer.exe	Task Switching	C:\\Windows\\explorer.exe	2026-08-07 10:21:46.902821+05:30	2026-08-07 10:21:47.906244+05:30	1	Neutral	Uncategorized
802	f48c33d7-1444-4790-bb55-d7c3f93ce4af	Administrator	brave.exe	EMP Console - Employee Monitoring Platform - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-07 10:21:47.906244+05:30	2026-08-07 10:21:56.899377+05:30	8	Neutral	Uncategorized
803	f48c33d7-1444-4790-bb55-d7c3f93ce4af	Administrator	Antigravity IDE.exe	ems - Antigravity IDE - walkthrough.md (Working Tree) (walkthrough.md) [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Antigravity IDE\\Antigravity IDE.exe	2026-08-07 10:21:56.899377+05:30	2026-08-07 10:22:34.900385+05:30	38	Neutral	Uncategorized
804	f48c33d7-1444-4790-bb55-d7c3f93ce4af	Administrator	Antigravity IDE.exe	ems - Antigravity IDE - .env [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Antigravity IDE\\Antigravity IDE.exe	2026-08-07 10:22:34.900385+05:30	2026-08-07 10:22:41.904245+05:30	7	Neutral	Uncategorized
805	f48c33d7-1444-4790-bb55-d7c3f93ce4af	Administrator	Antigravity IDE.exe	ems - Antigravity IDE - .env● [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Antigravity IDE\\Antigravity IDE.exe	2026-08-07 10:22:41.904245+05:30	2026-08-07 10:22:50.903494+05:30	8	Neutral	Uncategorized
806	f48c33d7-1444-4790-bb55-d7c3f93ce4af	Administrator	Antigravity IDE.exe	ems - Antigravity IDE - .env [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Antigravity IDE\\Antigravity IDE.exe	2026-08-07 10:22:50.903494+05:30	2026-08-07 10:23:35.89613+05:30	44	Neutral	Uncategorized
807	f48c33d7-1444-4790-bb55-d7c3f93ce4af	Administrator	brave.exe	EMP Console - Employee Monitoring Platform - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-07 10:23:35.89613+05:30	2026-08-07 10:23:43.892031+05:30	7	Neutral	Uncategorized
808	f48c33d7-1444-4790-bb55-d7c3f93ce4af	Administrator	Antigravity IDE.exe	ems - Antigravity IDE - .env [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Antigravity IDE\\Antigravity IDE.exe	2026-08-07 10:23:43.892031+05:30	2026-08-07 10:25:13.893121+05:30	90	Neutral	Uncategorized
809	f48c33d7-1444-4790-bb55-d7c3f93ce4af	Administrator	Antigravity IDE.exe	ems - Antigravity IDE - celerybeat-schedule [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Antigravity IDE\\Antigravity IDE.exe	2026-08-07 10:25:13.893121+05:30	2026-08-07 10:25:15.895538+05:30	2	Neutral	Uncategorized
810	f48c33d7-1444-4790-bb55-d7c3f93ce4af	Administrator	Antigravity IDE.exe	ems - Antigravity IDE - .env [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Antigravity IDE\\Antigravity IDE.exe	2026-08-07 10:25:15.895538+05:30	2026-08-07 10:26:54.903465+05:30	99	Neutral	Uncategorized
811	f48c33d7-1444-4790-bb55-d7c3f93ce4af	Administrator	brave.exe	EMP Console - Employee Monitoring Platform - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-07 10:26:54.903465+05:30	2026-08-07 10:27:51.898564+05:30	56	Neutral	Uncategorized
812	f48c33d7-1444-4790-bb55-d7c3f93ce4af	Administrator	explorer.exe	Unknown Window	C:\\Windows\\explorer.exe	2026-08-07 10:27:51.898564+05:30	2026-08-07 10:27:52.90013+05:30	1	Neutral	Uncategorized
813	f48c33d7-1444-4790-bb55-d7c3f93ce4af	Administrator	Antigravity IDE.exe	ems - Antigravity IDE - .env [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Antigravity IDE\\Antigravity IDE.exe	2026-08-07 10:27:52.90013+05:30	2026-08-07 10:28:10.899693+05:30	17	Neutral	Uncategorized
814	f48c33d7-1444-4790-bb55-d7c3f93ce4af	Administrator	Antigravity IDE.exe	ems - Antigravity IDE - 12-17-25_226f03ba.jpg [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Antigravity IDE\\Antigravity IDE.exe	2026-08-07 10:28:12.897489+05:30	2026-08-07 10:28:17.896209+05:30	4	Neutral	Uncategorized
815	f48c33d7-1444-4790-bb55-d7c3f93ce4af	Administrator	Antigravity IDE.exe	ems - Antigravity IDE - 12-27-26_c39d672e.jpg [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Antigravity IDE\\Antigravity IDE.exe	2026-08-07 10:28:17.896209+05:30	2026-08-07 10:28:18.900038+05:30	1	Neutral	Uncategorized
816	f48c33d7-1444-4790-bb55-d7c3f93ce4af	Administrator	Antigravity IDE.exe	ems - Antigravity IDE - 04-50-28_1881872f.jpg [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Antigravity IDE\\Antigravity IDE.exe	2026-08-07 10:28:18.900038+05:30	2026-08-07 10:28:24.917781+05:30	6	Neutral	Uncategorized
817	f48c33d7-1444-4790-bb55-d7c3f93ce4af	Administrator	Antigravity IDE.exe	ems - Antigravity IDE - .env [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Antigravity IDE\\Antigravity IDE.exe	2026-08-07 10:28:24.917781+05:30	2026-08-07 10:28:27.896291+05:30	2	Neutral	Uncategorized
818	f48c33d7-1444-4790-bb55-d7c3f93ce4af	Administrator	Antigravity IDE.exe	ems - Antigravity IDE - celerybeat-schedule-wal [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Antigravity IDE\\Antigravity IDE.exe	2026-08-07 10:28:27.896291+05:30	2026-08-07 10:28:45.896575+05:30	18	Neutral	Uncategorized
819	f48c33d7-1444-4790-bb55-d7c3f93ce4af	Administrator	Antigravity IDE.exe	ems - Antigravity IDE - .env [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Antigravity IDE\\Antigravity IDE.exe	2026-08-07 10:28:45.896575+05:30	2026-08-07 10:28:52.903029+05:30	7	Neutral	Uncategorized
820	f48c33d7-1444-4790-bb55-d7c3f93ce4af	Administrator	Antigravity IDE.exe	ems - Antigravity IDE - celerybeat-schedule-wal [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Antigravity IDE\\Antigravity IDE.exe	2026-08-07 10:28:52.903029+05:30	2026-08-07 10:29:07.897682+05:30	14	Neutral	Uncategorized
821	f48c33d7-1444-4790-bb55-d7c3f93ce4af	Administrator	brave.exe	New Tab - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-07 10:29:09.893453+05:30	2026-08-07 10:29:12.902135+05:30	3	Neutral	Uncategorized
822	f48c33d7-1444-4790-bb55-d7c3f93ce4af	Administrator	brave.exe	ChatGPT: Chat, Work, Create & Code with AI - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-07 10:29:12.902135+05:30	2026-08-07 10:29:15.89636+05:30	2	Neutral	Uncategorized
823	f48c33d7-1444-4790-bb55-d7c3f93ce4af	Administrator	brave.exe	ChatGPT - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-07 10:29:15.89636+05:30	2026-08-07 10:29:33.904695+05:30	18	Neutral	Uncategorized
824	f48c33d7-1444-4790-bb55-d7c3f93ce4af	Administrator	brave.exe	EBUSY Error File Issue - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-07 10:29:33.904695+05:30	2026-08-07 10:29:35.894449+05:30	1	Neutral	Uncategorized
825	f48c33d7-1444-4790-bb55-d7c3f93ce4af	Administrator	brave.exe	Celerybeat-schedule File Deletion Issue - Brave	C:\\Program Files\\BraveSoftware\\Brave-Browser\\Application\\brave.exe	2026-08-07 10:29:35.894449+05:30	2026-08-07 10:29:52.890454+05:30	16	Neutral	Uncategorized
826	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	msedge.exe	DevTools - 192.168.1.158:3000/	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-18 11:54:34.793592+05:30	2026-08-18 11:55:06.794434+05:30	32	Neutral	Uncategorized
827	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	msedge.exe	Sen7 Platform and 13 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-18 11:55:06.794434+05:30	2026-08-18 11:55:21.794066+05:30	14	Neutral	Uncategorized
828	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	msedge.exe	test_pipeline - Grid - Airflow and 13 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-18 11:55:21.794066+05:30	2026-08-18 11:56:03.790027+05:30	41	Neutral	Uncategorized
829	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	SearchHost.exe	Search	C:\\Windows\\SystemApps\\MicrosoftWindows.Client.CBS_cw5n1h2txyewy\\SearchHost.exe	2026-08-18 11:56:05.788685+05:30	2026-08-18 11:56:06.793881+05:30	1	Neutral	Uncategorized
830	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	WindowsTerminal.exe	Command Prompt	C:\\Program Files\\WindowsApps\\Microsoft.WindowsTerminal_1.24.11911.0_x64__8wekyb3d8bbwe\\WindowsTerminal.exe	2026-08-18 11:56:07.793731+05:30	2026-08-18 11:56:21.793958+05:30	14	Neutral	Uncategorized
831	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	WindowsTerminal.exe	Command Prompt - ssh  ubuntu@192.168.1.158	C:\\Program Files\\WindowsApps\\Microsoft.WindowsTerminal_1.24.11911.0_x64__8wekyb3d8bbwe\\WindowsTerminal.exe	2026-08-18 11:56:21.793958+05:30	2026-08-18 11:56:56.791478+05:30	34	Neutral	Uncategorized
832	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	WindowsTerminal.exe	ubuntu@Sen7: ~	C:\\Program Files\\WindowsApps\\Microsoft.WindowsTerminal_1.24.11911.0_x64__8wekyb3d8bbwe\\WindowsTerminal.exe	2026-08-18 11:56:56.791478+05:30	2026-08-18 11:57:02.792124+05:30	6	Neutral	Uncategorized
833	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	WindowsTerminal.exe	root@Sen7: /home/ubuntu	C:\\Program Files\\WindowsApps\\Microsoft.WindowsTerminal_1.24.11911.0_x64__8wekyb3d8bbwe\\WindowsTerminal.exe	2026-08-18 11:57:02.792124+05:30	2026-08-18 11:57:28.792934+05:30	26	Neutral	Uncategorized
834	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	explorer.exe	Task Switching	C:\\Windows\\explorer.exe	2026-08-18 11:57:28.792934+05:30	2026-08-18 11:57:29.794+05:30	1	Neutral	Uncategorized
835	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	WindowsTerminal.exe	root@Sen7: /home/ubuntu	C:\\Program Files\\WindowsApps\\Microsoft.WindowsTerminal_1.24.11911.0_x64__8wekyb3d8bbwe\\WindowsTerminal.exe	2026-08-18 11:57:29.794+05:30	2026-08-18 11:57:34.786915+05:30	4	Neutral	Uncategorized
836	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	explorer.exe	Task Switching	C:\\Windows\\explorer.exe	2026-08-18 11:57:34.786915+05:30	2026-08-18 11:57:36.799585+05:30	2	Neutral	Uncategorized
837	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	msedge.exe	Sen7 Platform and 13 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-18 11:57:36.799585+05:30	2026-08-18 11:57:39.79608+05:30	2	Neutral	Uncategorized
838	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	WindowsTerminal.exe	root@Sen7: /home/ubuntu	C:\\Program Files\\WindowsApps\\Microsoft.WindowsTerminal_1.24.11911.0_x64__8wekyb3d8bbwe\\WindowsTerminal.exe	2026-08-18 11:57:39.79608+05:30	2026-08-18 11:57:47.7902+05:30	7	Neutral	Uncategorized
839	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	msedge.exe	Sen7 Platform and 13 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-18 11:57:47.7902+05:30	2026-08-18 11:57:48.796016+05:30	1	Neutral	Uncategorized
840	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	msedge.exe	test_pipeline - Grid - Airflow and 13 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-18 11:57:48.796016+05:30	2026-08-18 11:58:02.797247+05:30	14	Neutral	Uncategorized
841	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	explorer.exe	Task Switching	C:\\Windows\\explorer.exe	2026-08-18 11:58:02.797247+05:30	2026-08-18 11:58:03.799745+05:30	1	Neutral	Uncategorized
842	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	explorer.exe	Task Switching	C:\\Windows\\explorer.exe	2026-08-18 11:58:04.795771+05:30	2026-08-18 11:58:05.800736+05:30	1	Neutral	Uncategorized
843	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	msedge.exe	test_pipeline - Grid - Airflow and 13 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-18 11:58:05.800736+05:30	2026-08-18 11:58:24.78744+05:30	18	Neutral	Uncategorized
844	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	explorer.exe	Task Switching	C:\\Windows\\explorer.exe	2026-08-18 11:58:24.78744+05:30	2026-08-18 11:58:25.800042+05:30	1	Neutral	Uncategorized
845	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	WindowsTerminal.exe	root@Sen7: /home/ubuntu	C:\\Program Files\\WindowsApps\\Microsoft.WindowsTerminal_1.24.11911.0_x64__8wekyb3d8bbwe\\WindowsTerminal.exe	2026-08-18 11:58:25.800042+05:30	2026-08-18 11:58:32.793783+05:30	6	Neutral	Uncategorized
846	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	msedge.exe	test_pipeline - Grid - Airflow and 13 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-18 11:58:33.790762+05:30	2026-08-18 11:58:39.799425+05:30	6	Neutral	Uncategorized
847	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	WindowsTerminal.exe	root@Sen7: /home/ubuntu	C:\\Program Files\\WindowsApps\\Microsoft.WindowsTerminal_1.24.11911.0_x64__8wekyb3d8bbwe\\WindowsTerminal.exe	2026-08-18 11:58:39.799425+05:30	2026-08-18 11:58:44.78676+05:30	4	Neutral	Uncategorized
848	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	explorer.exe	Unknown Window	C:\\Windows\\explorer.exe	2026-08-18 11:58:44.78676+05:30	2026-08-18 11:58:45.789005+05:30	1	Neutral	Uncategorized
849	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	explorer.exe	Task Switching	C:\\Windows\\explorer.exe	2026-08-18 11:58:45.789005+05:30	2026-08-18 11:58:46.790065+05:30	1	Neutral	Uncategorized
850	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	msedge.exe	Sen7 Platform and 13 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-18 11:58:47.788271+05:30	2026-08-18 11:58:49.79789+05:30	2	Neutral	Uncategorized
851	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	WindowsTerminal.exe	root@Sen7: /home/ubuntu	C:\\Program Files\\WindowsApps\\Microsoft.WindowsTerminal_1.24.11911.0_x64__8wekyb3d8bbwe\\WindowsTerminal.exe	2026-08-18 11:58:50.787691+05:30	2026-08-18 11:59:15.798578+05:30	25	Neutral	Uncategorized
852	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	explorer.exe	Task Switching	C:\\Windows\\explorer.exe	2026-08-18 11:59:15.798578+05:30	2026-08-18 11:59:18.788773+05:30	2	Neutral	Uncategorized
853	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	msedge.exe	Sen7 Platform and 13 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-18 11:59:18.788773+05:30	2026-08-18 11:59:22.787277+05:30	3	Neutral	Uncategorized
854	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	WindowsTerminal.exe	root@Sen7: /home/ubuntu	C:\\Program Files\\WindowsApps\\Microsoft.WindowsTerminal_1.24.11911.0_x64__8wekyb3d8bbwe\\WindowsTerminal.exe	2026-08-18 11:59:23.785993+05:30	2026-08-18 11:59:52.792822+05:30	29	Neutral	Uncategorized
855	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	msedge.exe	Disable Single Session Logic and 13 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-18 11:59:54.78711+05:30	2026-08-18 12:00:10.800468+05:30	16	Neutral	Uncategorized
856	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	msedge.exe	Disable Single Session Logic and 13 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-18 12:00:11.787198+05:30	2026-08-18 12:00:14.801512+05:30	3	Neutral	Uncategorized
857	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	msedge.exe	Ubuntu folder search cmd and 13 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-18 12:00:14.801512+05:30	2026-08-18 12:01:06.790368+05:30	51	Neutral	Uncategorized
858	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	WindowsTerminal.exe	root@Sen7: /home/ubuntu	C:\\Program Files\\WindowsApps\\Microsoft.WindowsTerminal_1.24.11911.0_x64__8wekyb3d8bbwe\\WindowsTerminal.exe	2026-08-18 12:01:07.789647+05:30	2026-08-18 12:01:26.798097+05:30	19	Neutral	Uncategorized
859	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	WindowsTerminal.exe	root@Sen7: /home/ubuntu/sen7-deploy	C:\\Program Files\\WindowsApps\\Microsoft.WindowsTerminal_1.24.11911.0_x64__8wekyb3d8bbwe\\WindowsTerminal.exe	2026-08-18 12:01:26.798097+05:30	2026-08-18 12:01:30.790109+05:30	3	Neutral	Uncategorized
860	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	WindowsTerminal.exe	root@Sen7: /home/ubuntu/sen7-deploy/dbt	C:\\Program Files\\WindowsApps\\Microsoft.WindowsTerminal_1.24.11911.0_x64__8wekyb3d8bbwe\\WindowsTerminal.exe	2026-08-18 12:01:30.790109+05:30	2026-08-18 12:01:34.801071+05:30	4	Neutral	Uncategorized
861	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	WindowsTerminal.exe	ubuntu@Sen7: ~	C:\\Program Files\\WindowsApps\\Microsoft.WindowsTerminal_1.24.11911.0_x64__8wekyb3d8bbwe\\WindowsTerminal.exe	2026-08-18 12:01:34.801071+05:30	2026-08-18 12:01:38.796819+05:30	3	Neutral	Uncategorized
862	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	explorer.exe	Task Switching	C:\\Windows\\explorer.exe	2026-08-18 12:01:38.796819+05:30	2026-08-18 12:01:40.80121+05:30	2	Neutral	Uncategorized
863	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	msedge.exe	Ubuntu folder search cmd and 13 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-18 12:01:40.80121+05:30	2026-08-18 12:01:44.797494+05:30	3	Neutral	Uncategorized
864	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	WindowsTerminal.exe	ubuntu@Sen7: ~	C:\\Program Files\\WindowsApps\\Microsoft.WindowsTerminal_1.24.11911.0_x64__8wekyb3d8bbwe\\WindowsTerminal.exe	2026-08-18 12:01:44.797494+05:30	2026-08-18 12:01:46.786851+05:30	1	Neutral	Uncategorized
865	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	msedge.exe	Ubuntu folder search cmd and 13 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-18 12:01:46.786851+05:30	2026-08-18 12:01:59.787978+05:30	13	Neutral	Uncategorized
866	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	WindowsTerminal.exe	ubuntu@Sen7: ~	C:\\Program Files\\WindowsApps\\Microsoft.WindowsTerminal_1.24.11911.0_x64__8wekyb3d8bbwe\\WindowsTerminal.exe	2026-08-18 12:01:59.787978+05:30	2026-08-18 12:02:00.794111+05:30	1	Neutral	Uncategorized
867	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	msedge.exe	Ubuntu folder search cmd and 13 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-18 12:02:00.794111+05:30	2026-08-18 12:02:03.786461+05:30	2	Neutral	Uncategorized
868	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	explorer.exe	Task Switching	C:\\Windows\\explorer.exe	2026-08-18 12:02:03.786461+05:30	2026-08-18 12:02:04.795404+05:30	1	Neutral	Uncategorized
869	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	msedge.exe	Sen7 Platform and 13 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-18 12:02:04.795404+05:30	2026-08-18 12:03:05.793593+05:30	60	Neutral	Uncategorized
870	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	msedge.exe	test_pipeline - Grid - Airflow and 13 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-18 12:03:05.793593+05:30	2026-08-18 12:03:20.788458+05:30	14	Neutral	Uncategorized
871	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	msedge.exe	Sen7 Platform and 13 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-18 12:03:20.788458+05:30	2026-08-18 12:03:21.795585+05:30	1	Neutral	Uncategorized
872	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	msedge.exe	test_pipeline - Grid - Airflow and 13 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-18 12:03:21.795585+05:30	2026-08-18 12:03:28.797633+05:30	7	Neutral	Uncategorized
873	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	msedge.exe	Sen7 Platform and 13 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-18 12:03:29.794901+05:30	2026-08-18 12:03:31.793835+05:30	1	Neutral	Uncategorized
874	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	msedge.exe	test_pipeline - Grid - Airflow and 13 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-18 12:03:31.793835+05:30	2026-08-18 12:03:46.796568+05:30	15	Neutral	Uncategorized
875	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	WindowsTerminal.exe	ubuntu@Sen7: ~	C:\\Program Files\\WindowsApps\\Microsoft.WindowsTerminal_1.24.11911.0_x64__8wekyb3d8bbwe\\WindowsTerminal.exe	2026-08-18 12:03:46.796568+05:30	2026-08-18 12:03:55.787671+05:30	8	Neutral	Uncategorized
876	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	WindowsTerminal.exe	root@Sen7: /home/ubuntu	C:\\Program Files\\WindowsApps\\Microsoft.WindowsTerminal_1.24.11911.0_x64__8wekyb3d8bbwe\\WindowsTerminal.exe	2026-08-18 12:03:55.787671+05:30	2026-08-18 12:04:07.800974+05:30	12	Neutral	Uncategorized
877	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	msedge.exe	test_pipeline - Grid - Airflow and 13 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-18 12:04:07.800974+05:30	2026-08-18 12:04:19.800399+05:30	11	Neutral	Uncategorized
878	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	WindowsTerminal.exe	root@Sen7: /home/ubuntu	C:\\Program Files\\WindowsApps\\Microsoft.WindowsTerminal_1.24.11911.0_x64__8wekyb3d8bbwe\\WindowsTerminal.exe	2026-08-18 12:04:19.800399+05:30	2026-08-18 12:04:28.791389+05:30	8	Neutral	Uncategorized
913	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	msedge.exe	Meet – wmn-vyej-ycd and 13 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-18 12:12:11.793344+05:30	2026-08-18 12:12:38.789594+05:30	26	Neutral	Uncategorized
914	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	msedge.exe	test_pipeline - Grid - Airflow and 13 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-18 12:12:38.789594+05:30	2026-08-18 12:12:40.790493+05:30	2	Neutral	Uncategorized
915	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	msedge.exe	Sen7 Platform and 13 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-18 12:12:40.790493+05:30	2026-08-18 12:12:43.787201+05:30	2	Neutral	Uncategorized
916	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	msedge.exe	Meet – wmn-vyej-ycd and 13 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-18 12:12:43.787201+05:30	2026-08-18 12:13:15.800423+05:30	32	Neutral	Uncategorized
917	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	msedge.exe	test_pipeline - Grid - Airflow and 13 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-18 12:13:15.800423+05:30	2026-08-18 12:13:17.795673+05:30	1	Neutral	Uncategorized
918	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	msedge.exe	Sen7 Platform and 13 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-18 12:13:17.795673+05:30	2026-08-18 12:13:28.798679+05:30	11	Neutral	Uncategorized
879	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	msedge.exe	test_pipeline - Grid - Airflow and 13 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-18 12:04:28.791389+05:30	2026-08-18 12:07:35.800196+05:30	187	Neutral	Uncategorized
880	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	WindowsTerminal.exe	root@Sen7: /home/ubuntu	C:\\Program Files\\WindowsApps\\Microsoft.WindowsTerminal_1.24.11911.0_x64__8wekyb3d8bbwe\\WindowsTerminal.exe	2026-08-18 12:07:35.800196+05:30	2026-08-18 12:07:44.79202+05:30	8	Neutral	Uncategorized
881	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	WindowsTerminal.exe	root@Sen7: /home/ubuntu/sen7-deploy/dbt	C:\\Program Files\\WindowsApps\\Microsoft.WindowsTerminal_1.24.11911.0_x64__8wekyb3d8bbwe\\WindowsTerminal.exe	2026-08-18 12:07:44.79202+05:30	2026-08-18 12:07:51.786777+05:30	6	Neutral	Uncategorized
882	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	WindowsTerminal.exe	root@Sen7: /home/ubuntu/sen7-deploy/dbt/test	C:\\Program Files\\WindowsApps\\Microsoft.WindowsTerminal_1.24.11911.0_x64__8wekyb3d8bbwe\\WindowsTerminal.exe	2026-08-18 12:07:51.786777+05:30	2026-08-18 12:07:53.786514+05:30	1	Neutral	Uncategorized
883	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	WindowsTerminal.exe	root@Sen7: /home/ubuntu/sen7-deploy/dbt	C:\\Program Files\\WindowsApps\\Microsoft.WindowsTerminal_1.24.11911.0_x64__8wekyb3d8bbwe\\WindowsTerminal.exe	2026-08-18 12:07:53.786514+05:30	2026-08-18 12:07:55.795337+05:30	2	Neutral	Uncategorized
884	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	WindowsTerminal.exe	root@Sen7: /home/ubuntu/sen7-deploy/dbt/models	C:\\Program Files\\WindowsApps\\Microsoft.WindowsTerminal_1.24.11911.0_x64__8wekyb3d8bbwe\\WindowsTerminal.exe	2026-08-18 12:07:55.795337+05:30	2026-08-18 12:07:58.797367+05:30	3	Neutral	Uncategorized
885	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	WindowsTerminal.exe	root@Sen7: /home/ubuntu/sen7-deploy/dbt/models/tenants	C:\\Program Files\\WindowsApps\\Microsoft.WindowsTerminal_1.24.11911.0_x64__8wekyb3d8bbwe\\WindowsTerminal.exe	2026-08-18 12:07:58.797367+05:30	2026-08-18 12:08:00.794007+05:30	1	Neutral	Uncategorized
886	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	WindowsTerminal.exe	root@Sen7: /home/ubuntu/sen7-deploy/dbt/models/tenants/test	C:\\Program Files\\WindowsApps\\Microsoft.WindowsTerminal_1.24.11911.0_x64__8wekyb3d8bbwe\\WindowsTerminal.exe	2026-08-18 12:08:00.794007+05:30	2026-08-18 12:08:04.797156+05:30	4	Neutral	Uncategorized
887	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	WindowsTerminal.exe	root@Sen7: /home/ubuntu/sen7-deploy/dbt/models/tenants	C:\\Program Files\\WindowsApps\\Microsoft.WindowsTerminal_1.24.11911.0_x64__8wekyb3d8bbwe\\WindowsTerminal.exe	2026-08-18 12:08:04.797156+05:30	2026-08-18 12:08:07.797259+05:30	3	Neutral	Uncategorized
888	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	WindowsTerminal.exe	root@Sen7: /home/ubuntu/sen7-deploy/dbt/models/tenants/test	C:\\Program Files\\WindowsApps\\Microsoft.WindowsTerminal_1.24.11911.0_x64__8wekyb3d8bbwe\\WindowsTerminal.exe	2026-08-18 12:08:07.797259+05:30	2026-08-18 12:08:42.78798+05:30	34	Neutral	Uncategorized
889	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	WindowsTerminal.exe	root@Sen7: /home/ubuntu/sen7-deploy/dbt/models/tenants	C:\\Program Files\\WindowsApps\\Microsoft.WindowsTerminal_1.24.11911.0_x64__8wekyb3d8bbwe\\WindowsTerminal.exe	2026-08-18 12:08:42.78798+05:30	2026-08-18 12:08:44.800423+05:30	2	Neutral	Uncategorized
890	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	WindowsTerminal.exe	root@Sen7: /home/ubuntu/sen7-deploy/dbt/models/tenants/test	C:\\Program Files\\WindowsApps\\Microsoft.WindowsTerminal_1.24.11911.0_x64__8wekyb3d8bbwe\\WindowsTerminal.exe	2026-08-18 12:08:44.800423+05:30	2026-08-18 12:08:52.798642+05:30	7	Neutral	Uncategorized
891	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	WindowsTerminal.exe	root@Sen7: /home/ubuntu/sen7-deploy/dbt/models/tenants	C:\\Program Files\\WindowsApps\\Microsoft.WindowsTerminal_1.24.11911.0_x64__8wekyb3d8bbwe\\WindowsTerminal.exe	2026-08-18 12:08:52.798642+05:30	2026-08-18 12:08:53.798756+05:30	1	Neutral	Uncategorized
892	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	WindowsTerminal.exe	root@Sen7: /home/ubuntu/sen7-deploy/dbt/models/tenants	C:\\Program Files\\WindowsApps\\Microsoft.WindowsTerminal_1.24.11911.0_x64__8wekyb3d8bbwe\\WindowsTerminal.exe	2026-08-18 12:08:54.796716+05:30	2026-08-18 12:09:11.796586+05:30	16	Neutral	Uncategorized
893	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	explorer.exe	Task Switching	C:\\Windows\\explorer.exe	2026-08-18 12:09:11.796586+05:30	2026-08-18 12:09:12.796773+05:30	1	Neutral	Uncategorized
894	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	msedge.exe	test_pipeline - Grid - Airflow and 13 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-18 12:09:12.796773+05:30	2026-08-18 12:09:13.798312+05:30	1	Neutral	Uncategorized
895	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	msedge.exe	Sen7 Platform and 13 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-18 12:09:13.798312+05:30	2026-08-18 12:09:52.787232+05:30	38	Neutral	Uncategorized
896	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	msedge.exe	DevTools - 192.168.1.158:3000/	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-18 12:09:52.787232+05:30	2026-08-18 12:09:53.799519+05:30	1	Neutral	Uncategorized
897	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	msedge.exe	Sen7 Platform and 13 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-18 12:09:53.799519+05:30	2026-08-18 12:10:04.800354+05:30	11	Neutral	Uncategorized
898	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	msedge.exe	test_pipeline - Grid - Airflow and 13 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-18 12:10:04.800354+05:30	2026-08-18 12:10:20.797419+05:30	15	Neutral	Uncategorized
899	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	msedge.exe	test_pipeline - Grid - Airflow and 13 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-18 12:10:22.787526+05:30	2026-08-18 12:10:23.792943+05:30	1	Neutral	Uncategorized
900	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	WindowsTerminal.exe	root@Sen7: /home/ubuntu/sen7-deploy/dbt/models/tenants	C:\\Program Files\\WindowsApps\\Microsoft.WindowsTerminal_1.24.11911.0_x64__8wekyb3d8bbwe\\WindowsTerminal.exe	2026-08-18 12:10:24.791423+05:30	2026-08-18 12:10:50.788979+05:30	25	Neutral	Uncategorized
901	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	msedge.exe	test_pipeline - Grid - Airflow and 13 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-18 12:10:50.788979+05:30	2026-08-18 12:10:51.791011+05:30	1	Neutral	Uncategorized
902	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	WindowsTerminal.exe	root@Sen7: /home/ubuntu/sen7-deploy/dbt/models/tenants	C:\\Program Files\\WindowsApps\\Microsoft.WindowsTerminal_1.24.11911.0_x64__8wekyb3d8bbwe\\WindowsTerminal.exe	2026-08-18 12:10:51.791011+05:30	2026-08-18 12:10:52.793654+05:30	1	Neutral	Uncategorized
903	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	msedge.exe	test_pipeline - Grid - Airflow and 13 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-18 12:10:52.793654+05:30	2026-08-18 12:11:01.788219+05:30	8	Neutral	Uncategorized
904	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	WindowsTerminal.exe	root@Sen7: /home/ubuntu/sen7-deploy/dbt/models/tenants	C:\\Program Files\\WindowsApps\\Microsoft.WindowsTerminal_1.24.11911.0_x64__8wekyb3d8bbwe\\WindowsTerminal.exe	2026-08-18 12:11:01.788219+05:30	2026-08-18 12:11:04.789352+05:30	3	Neutral	Uncategorized
905	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	msedge.exe	test_pipeline - Grid - Airflow and 13 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-18 12:11:04.789352+05:30	2026-08-18 12:11:07.796018+05:30	3	Neutral	Uncategorized
906	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	msedge.exe	Sen7 Platform and 13 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-18 12:11:08.791525+05:30	2026-08-18 12:11:11.79191+05:30	3	Neutral	Uncategorized
907	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	explorer.exe	Task Switching	C:\\Windows\\explorer.exe	2026-08-18 12:11:11.79191+05:30	2026-08-18 12:11:12.800886+05:30	1	Neutral	Uncategorized
908	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	WindowsTerminal.exe	root@Sen7: /home/ubuntu/sen7-deploy/dbt/models/tenants	C:\\Program Files\\WindowsApps\\Microsoft.WindowsTerminal_1.24.11911.0_x64__8wekyb3d8bbwe\\WindowsTerminal.exe	2026-08-18 12:11:12.800886+05:30	2026-08-18 12:11:27.799547+05:30	14	Neutral	Uncategorized
909	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	explorer.exe	Task Switching	C:\\Windows\\explorer.exe	2026-08-18 12:11:27.799547+05:30	2026-08-18 12:11:28.800628+05:30	1	Neutral	Uncategorized
910	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	msedge.exe	Sen7 Platform and 13 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-18 12:11:28.800628+05:30	2026-08-18 12:11:31.791462+05:30	2	Neutral	Uncategorized
911	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	msedge.exe	test_pipeline - Grid - Airflow and 13 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-18 12:11:31.791462+05:30	2026-08-18 12:11:57.79017+05:30	25	Neutral	Uncategorized
912	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	msedge.exe	Sen7 Platform and 13 more pages - Personal - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-08-18 12:11:57.79017+05:30	2026-08-18 12:12:11.793344+05:30	14	Neutral	Uncategorized
919	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	explorer.exe	emp-agent-Amvion - File Explorer	C:\\Windows\\explorer.exe	2026-11-19 08:55:52.969617+05:30	2026-11-19 08:55:55.979826+05:30	3	Neutral	Uncategorized
920	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	explorer.exe	This PC - File Explorer	C:\\Windows\\explorer.exe	2026-11-19 08:55:55.979826+05:30	2026-11-19 08:55:58.971568+05:30	2	Neutral	Uncategorized
921	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	explorer.exe	Local Disk (C:) - File Explorer	C:\\Windows\\explorer.exe	2026-11-19 08:55:58.971568+05:30	2026-11-19 08:56:03.975336+05:30	5	Neutral	Uncategorized
922	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	explorer.exe	This PC - File Explorer	C:\\Windows\\explorer.exe	2026-11-19 08:56:03.975336+05:30	2026-11-19 08:56:05.976991+05:30	2	Neutral	Uncategorized
923	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	explorer.exe	Downloads - File Explorer	C:\\Windows\\explorer.exe	2026-11-19 12:25:26.154255+05:30	2026-11-19 12:25:27.16811+05:30	1	Neutral	Uncategorized
924	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	explorer.exe	emp-agent-Amvion (6) - File Explorer	C:\\Windows\\explorer.exe	2026-11-19 12:25:27.16811+05:30	2026-11-19 12:25:31.160322+05:30	3	Neutral	Uncategorized
925	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	Unknown Window	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-19 12:25:31.160322+05:30	2026-11-19 12:25:32.164653+05:30	1	Neutral	Uncategorized
926	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	Directory listing for / - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-19 12:25:40.156032+05:30	2026-11-19 12:25:43.166023+05:30	3	Neutral	Uncategorized
927	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	Directory listing for / - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-19 12:32:55.169928+05:30	2026-11-19 12:32:57.222231+05:30	2	Neutral	Uncategorized
928	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	New tab and 1 more page - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-19 12:32:57.222231+05:30	2026-11-19 12:33:05.165098+05:30	7	Neutral	Uncategorized
929	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	Directory listing for / - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-19 12:33:05.165098+05:30	2026-11-19 12:33:08.266861+05:30	3	Neutral	Uncategorized
930	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	New tab and 1 more page - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-19 12:33:08.266861+05:30	2026-11-19 12:33:12.164192+05:30	3	Neutral	Uncategorized
931	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	bing.com/alink/link?url=https%3A%2f%2fclk.tradedoubler.com%2fclick%3Fp%3D401531%26a%3D3449994%26epi%3Denin-edge-topsites-curated&source=msn-ntp&h=Sx1t4xcmDr7RTg%2ByEL%2B0%2fJIHnUN4Q9bI58sK1FIIaz0%3D&aff=p&p=origin%3Astartexperience and 2 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-19 12:33:12.164192+05:30	2026-11-19 12:33:14.164581+05:30	2	Neutral	Uncategorized
932	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	clk.tradedoubler.com/click?p=401531&a=3449994&epi=enin-edge-topsites-curated and 2 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-19 12:33:14.164581+05:30	2026-11-19 12:33:16.407085+05:30	2	Neutral	Uncategorized
933	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	Aw Base New Inline 2025 At Store Online - Buy Aw Base New Inline 2025 At Online at Best Price in India | Flipkart.com and 2 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-19 12:33:16.407085+05:30	2026-11-19 12:33:24.164836+05:30	7	Neutral	Uncategorized
934	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	Aw Base New Inline 2025 At Store Online - Buy Aw Base New Inline 2025 At Online at Best Price in India | Flipkart.com and 2 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-19 12:33:49.164522+05:30	2026-11-19 12:33:53.155719+05:30	3	Neutral	Uncategorized
935	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	Aw Base New Inline 2025 At Store Online - Buy Aw Base New Inline 2025 At Online at Best Price in India | Flipkart.com and 2 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-19 12:33:59.16723+05:30	2026-11-19 12:34:04.157501+05:30	4	Neutral	Uncategorized
936	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	New tab and 2 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-19 12:34:31.158991+05:30	2026-11-19 12:34:33.164176+05:30	2	Neutral	Uncategorized
937	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	New tab and 2 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-19 12:44:13.165894+05:30	2026-11-19 12:44:15.166071+05:30	2	Neutral	Uncategorized
938	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	Directory listing for / - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-19 12:44:16.155602+05:30	2026-11-19 12:44:19.166659+05:30	3	Neutral	Uncategorized
939	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	Directory listing for / - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-19 12:45:58.156714+05:30	2026-11-19 12:46:00.163393+05:30	2	Neutral	Uncategorized
940	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	Directory listing for / - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-19 13:55:07.164954+05:30	2026-11-19 13:55:12.165425+05:30	5	Neutral	Uncategorized
941	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	New tab - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-19 13:55:13.160851+05:30	2026-11-19 13:55:14.166673+05:30	1	Neutral	Uncategorized
942	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	explorer.exe	Program Manager	C:\\Windows\\explorer.exe	2026-11-19 13:55:14.166673+05:30	2026-11-19 13:55:17.17051+05:30	3	Neutral	Uncategorized
943	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	explorer.exe	Home - File Explorer	C:\\Windows\\explorer.exe	2026-11-19 13:55:17.17051+05:30	2026-11-19 13:55:20.160125+05:30	2	Neutral	Uncategorized
944	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	explorer.exe	Unknown Window	C:\\Windows\\explorer.exe	2026-11-19 13:55:20.160125+05:30	2026-11-19 13:55:22.16851+05:30	2	Neutral	Uncategorized
945	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	New tab - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-19 13:55:22.16851+05:30	2026-11-19 13:55:24.170443+05:30	2	Neutral	Uncategorized
946	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	explorer.exe	Unknown Window	C:\\Windows\\explorer.exe	2026-11-19 13:55:24.170443+05:30	2026-11-19 13:55:26.160257+05:30	1	Neutral	Uncategorized
947	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	explorer.exe	Unknown Window	C:\\Windows\\explorer.exe	2026-11-19 13:55:31.162158+05:30	2026-11-19 13:55:32.166215+05:30	1	Neutral	Uncategorized
948	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	New tab - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-19 13:55:32.166215+05:30	2026-11-19 13:55:37.161787+05:30	4	Neutral	Uncategorized
949	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	youtube - Search - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-19 13:55:37.161787+05:30	2026-11-19 13:55:42.162812+05:30	5	Neutral	Uncategorized
950	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	New tab and 1 more page - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-19 13:55:42.162812+05:30	2026-11-19 13:55:46.172802+05:30	4	Neutral	Uncategorized
951	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	GitHub · Change is constant. GitHub keeps you ahead. · GitHub · GitHub and 1 more page - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-19 13:55:46.172802+05:30	2026-11-19 13:55:51.157819+05:30	4	Neutral	Uncategorized
952	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	GitHub · Change is constant. GitHub keeps you ahead. · GitHub · GitHub - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-19 13:55:51.157819+05:30	2026-11-19 13:55:53.155954+05:30	1	Neutral	Uncategorized
953	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	GitHub · Change is constant. GitHub keeps you ahead. · GitHub · GitHub - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-19 13:55:55.167306+05:30	2026-11-19 13:55:57.167136+05:30	1	Neutral	Uncategorized
954	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	GitHub · Change is constant. GitHub keeps you ahead. · GitHub · GitHub - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-20 09:26:15.166135+05:30	2026-11-20 09:26:19.163957+05:30	3	Neutral	Uncategorized
955	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	explorer.exe	Home - File Explorer	C:\\Windows\\explorer.exe	2026-11-20 09:26:20.155994+05:30	2026-11-20 09:26:24.166848+05:30	4	Neutral	Uncategorized
956	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	explorer.exe	This PC - File Explorer	C:\\Windows\\explorer.exe	2026-11-20 09:26:24.166848+05:30	2026-11-20 09:26:26.16564+05:30	1	Neutral	Uncategorized
957	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	explorer.exe	Local Disk (C:) - File Explorer	C:\\Windows\\explorer.exe	2026-11-20 09:26:26.16564+05:30	2026-11-20 09:26:28.161662+05:30	1	Neutral	Uncategorized
958	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	explorer.exe	Program Files - File Explorer	C:\\Windows\\explorer.exe	2026-11-20 09:26:28.161662+05:30	2026-11-20 09:26:30.165054+05:30	2	Neutral	Uncategorized
959	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	explorer.exe	EMPAgent - File Explorer	C:\\Windows\\explorer.exe	2026-11-20 09:26:30.165054+05:30	2026-11-20 09:26:33.162767+05:30	2	Neutral	Uncategorized
960	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	explorer.exe	This PC - File Explorer	C:\\Windows\\explorer.exe	2026-11-20 09:26:33.162767+05:30	2026-11-20 09:26:35.159496+05:30	1	Neutral	Uncategorized
961	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	explorer.exe	emp-agent-Amvion (6) - File Explorer	C:\\Windows\\explorer.exe	2026-11-20 09:26:36.15794+05:30	2026-11-20 09:26:40.164241+05:30	4	Neutral	Uncategorized
962	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	OpenWith.exe	Unknown Window	C:\\Windows\\System32\\OpenWith.exe	2026-11-20 09:26:40.164241+05:30	2026-11-20 09:26:42.173425+05:30	2	Neutral	Uncategorized
963	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Notepad.exe	config.json - Notepad	C:\\Program Files\\WindowsApps\\Microsoft.WindowsNotepad_11.2609.11.0_x64__8wekyb3d8bbwe\\Notepad\\Notepad.exe	2026-11-20 09:26:44.160419+05:30	2026-11-20 09:26:48.165657+05:30	4	Neutral	Uncategorized
964	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Notepad.exe	*config.json - Notepad	C:\\Program Files\\WindowsApps\\Microsoft.WindowsNotepad_11.2609.11.0_x64__8wekyb3d8bbwe\\Notepad\\Notepad.exe	2026-11-20 09:26:48.165657+05:30	2026-11-20 09:26:50.166107+05:30	2	Neutral	Uncategorized
965	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Notepad.exe	config.json - Notepad	C:\\Program Files\\WindowsApps\\Microsoft.WindowsNotepad_11.2609.11.0_x64__8wekyb3d8bbwe\\Notepad\\Notepad.exe	2026-11-20 09:26:50.166107+05:30	2026-11-20 09:26:57.16543+05:30	6	Neutral	Uncategorized
966	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Notepad.exe	Untitled - Notepad	C:\\Program Files\\WindowsApps\\Microsoft.WindowsNotepad_11.2609.11.0_x64__8wekyb3d8bbwe\\Notepad\\Notepad.exe	2026-11-20 09:26:57.16543+05:30	2026-11-20 09:26:59.155327+05:30	1	Neutral	Uncategorized
967	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	explorer.exe	emp-agent-Amvion (6) - File Explorer	C:\\Windows\\explorer.exe	2026-11-20 09:26:59.155327+05:30	2026-11-20 09:27:03.167399+05:30	4	Neutral	Uncategorized
968	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	GitHub · Change is constant. GitHub keeps you ahead. · GitHub · GitHub - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-20 09:27:03.167399+05:30	2026-11-20 09:27:07.167736+05:30	4	Neutral	Uncategorized
969	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	explorer.exe	Home - File Explorer	C:\\Windows\\explorer.exe	2026-11-20 09:27:07.167736+05:30	2026-11-20 09:27:10.158312+05:30	2	Neutral	Uncategorized
970	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	explorer.exe	Downloads - File Explorer	C:\\Windows\\explorer.exe	2026-11-20 09:27:10.158312+05:30	2026-11-20 09:27:13.160383+05:30	3	Neutral	Uncategorized
971	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	explorer.exe	Task Switching	C:\\Windows\\explorer.exe	2026-11-20 09:27:24.158233+05:30	2026-11-20 09:27:25.163937+05:30	1	Neutral	Uncategorized
972	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	explorer.exe	Downloads - File Explorer	C:\\Windows\\explorer.exe	2026-11-20 09:27:26.156151+05:30	2026-11-20 09:27:30.157924+05:30	4	Neutral	Uncategorized
973	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	explorer.exe	Downloads - File Explorer	C:\\Windows\\explorer.exe	2026-11-20 09:33:24.169633+05:30	2026-11-20 09:33:26.163084+05:30	1	Neutral	Uncategorized
974	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	explorer.exe	Downloads - File Explorer	C:\\Windows\\explorer.exe	2026-11-23 09:02:31.791398+05:30	2026-11-23 09:02:37.481531+05:30	5	Neutral	Uncategorized
975	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	explorer.exe	emp-agent-Amvion (6) - File Explorer	C:\\Windows\\explorer.exe	2026-11-23 09:02:37.481531+05:30	2026-11-23 09:02:40.476588+05:30	2	Neutral	Uncategorized
976	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	explorer.exe	Window Dialog	C:\\Windows\\explorer.exe	2026-11-23 09:02:40.476588+05:30	2026-11-23 09:02:42.476759+05:30	2	Neutral	Uncategorized
977	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	explorer.exe	Unknown Window	C:\\Windows\\explorer.exe	2026-11-23 09:02:42.476759+05:30	2026-11-23 09:02:45.485661+05:30	3	Neutral	Uncategorized
978	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	explorer.exe	emp-agent-Amvion (6) - File Explorer	C:\\Windows\\explorer.exe	2026-11-23 09:02:45.485661+05:30	2026-11-23 09:02:49.485737+05:30	4	Neutral	Uncategorized
979	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	emp-uninstall.exe	Bizmarg SLens Agent - Uninstaller	C:\\Users\\Administrator\\Downloads\\emp-agent-Amvion (6)\\emp-uninstall.exe	2026-11-23 09:02:49.485737+05:30	2026-11-23 09:02:51.488586+05:30	2	Neutral	Uncategorized
980	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	Unknown Window	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 10:37:28.756402+05:30	2026-11-25 10:37:31.76996+05:30	3	Neutral	Uncategorized
981	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	Amvion Chat & Workspaces and 2 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 10:42:33.753947+05:30	2026-11-25 10:42:35.756516+05:30	2	Neutral	Uncategorized
982	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	explorer.exe	Unknown Window	C:\\Windows\\explorer.exe	2026-11-25 10:42:35.756516+05:30	2026-11-25 10:42:37.758676+05:30	2	Neutral	Uncategorized
983	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	explorer.exe	Program Files - File Explorer	C:\\Windows\\explorer.exe	2026-11-25 10:42:37.758676+05:30	2026-11-25 10:42:42.759056+05:30	5	Neutral	Uncategorized
984	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	explorer.exe	EMPAgent - File Explorer	C:\\Windows\\explorer.exe	2026-11-25 10:42:42.759056+05:30	2026-11-25 10:42:45.757039+05:30	2	Neutral	Uncategorized
985	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	explorer.exe	Downloads - File Explorer	C:\\Windows\\explorer.exe	2026-11-25 10:42:45.757039+05:30	2026-11-25 10:43:10.756753+05:30	24	Neutral	Uncategorized
986	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	explorer.exe	Local Disk (C:) - File Explorer	C:\\Windows\\explorer.exe	2026-11-25 10:43:10.756753+05:30	2026-11-25 10:43:12.759054+05:30	2	Neutral	Uncategorized
987	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	explorer.exe	EMPAgent - File Explorer	C:\\Windows\\explorer.exe	2026-11-25 10:43:13.756728+05:30	2026-11-25 10:43:16.764554+05:30	3	Neutral	Uncategorized
988	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	Amvion Chat & Workspaces and 2 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 10:44:12.758825+05:30	2026-11-25 10:44:16.82107+05:30	4	Neutral	Uncategorized
989	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 10:44:16.82107+05:30	2026-11-25 10:44:20.765707+05:30	3	Neutral	Uncategorized
990	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 10:45:03.782067+05:30	2026-11-25 10:45:05.760693+05:30	1	Neutral	Uncategorized
991	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	Amvion Chat & Workspaces and 2 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 10:45:05.760693+05:30	2026-11-25 10:45:06.805678+05:30	1	Neutral	Uncategorized
992	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 10:50:48.760407+05:30	2026-11-25 10:50:52.757962+05:30	3	Neutral	Uncategorized
993	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 10:52:01.764828+05:30	2026-11-25 10:52:05.76136+05:30	3	Neutral	Uncategorized
994	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 10:53:04.76279+05:30	2026-11-25 10:53:07.763854+05:30	3	Neutral	Uncategorized
995	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 10:53:36.774748+05:30	2026-11-25 10:53:38.755904+05:30	1	Neutral	Uncategorized
996	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 10:54:13.754058+05:30	2026-11-25 10:54:16.775972+05:30	3	Neutral	Uncategorized
997	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 10:56:25.756753+05:30	2026-11-25 10:56:41.763712+05:30	16	Neutral	Uncategorized
998	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 10:57:46.760721+05:30	2026-11-25 10:57:49.756184+05:30	2	Neutral	Uncategorized
999	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	SearchHost.exe	Search	C:\\Windows\\SystemApps\\MicrosoftWindows.Client.CBS_cw5n1h2txyewy\\SearchHost.exe	2026-11-25 10:57:49.756184+05:30	2026-11-25 10:57:51.809005+05:30	2	Neutral	Uncategorized
1000	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	explorer.exe	Unknown Window	C:\\Windows\\explorer.exe	2026-11-25 10:57:51.809005+05:30	2026-11-25 10:57:53.75515+05:30	1	Neutral	Uncategorized
1001	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	explorer.exe	Control Panel	C:\\Windows\\explorer.exe	2026-11-25 10:57:53.75515+05:30	2026-11-25 10:57:56.757293+05:30	3	Neutral	Uncategorized
1002	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	explorer.exe	Programs and Features	C:\\Windows\\explorer.exe	2026-11-25 10:57:56.757293+05:30	2026-11-25 10:58:38.757462+05:30	42	Neutral	Uncategorized
1003	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	explorer.exe	Unknown Window	C:\\Windows\\explorer.exe	2026-11-25 10:58:38.757462+05:30	2026-11-25 10:58:41.883341+05:30	3	Neutral	Uncategorized
1004	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 10:58:41.883341+05:30	2026-11-25 10:58:45.75653+05:30	3	Neutral	Uncategorized
1005	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Taskmgr.exe	Task Manager	C:\\Windows\\System32\\Taskmgr.exe	2026-11-25 10:58:46.756782+05:30	2026-11-25 10:58:54.756742+05:30	7	Neutral	Uncategorized
1006	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Taskmgr.exe	Task Manager	C:\\Windows\\System32\\Taskmgr.exe	2026-11-25 10:59:13.756573+05:30	2026-11-25 10:59:55.762458+05:30	42	Neutral	Uncategorized
1007	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 10:59:55.762458+05:30	2026-11-25 10:59:57.751552+05:30	1	Neutral	Uncategorized
1008	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	explorer.exe	EMPAgent - File Explorer	C:\\Windows\\explorer.exe	2026-11-25 10:59:57.751552+05:30	2026-11-25 11:00:04.766192+05:30	7	Neutral	Uncategorized
1009	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	explorer.exe	Local Disk (C:) - File Explorer	C:\\Windows\\explorer.exe	2026-11-25 11:00:04.766192+05:30	2026-11-25 11:00:06.754271+05:30	1	Neutral	Uncategorized
1010	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	explorer.exe	Program Files - File Explorer	C:\\Windows\\explorer.exe	2026-11-25 11:00:06.754271+05:30	2026-11-25 11:00:12.755254+05:30	6	Neutral	Uncategorized
1011	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	explorer.exe	Program Files - File Explorer	C:\\Windows\\explorer.exe	2026-11-25 11:00:33.75856+05:30	2026-11-25 11:00:36.757613+05:30	2	Neutral	Uncategorized
1012	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	explorer.exe	Program Files - File Explorer	C:\\Windows\\explorer.exe	2026-11-25 11:02:03.755841+05:30	2026-11-25 11:02:04.757169+05:30	1	Neutral	Uncategorized
1013	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	explorer.exe	Task Switching	C:\\Windows\\explorer.exe	2026-11-25 11:02:04.757169+05:30	2026-11-25 11:02:05.761773+05:30	1	Neutral	Uncategorized
1014	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	explorer.exe	Program Files - File Explorer	C:\\Windows\\explorer.exe	2026-11-25 11:02:06.754886+05:30	2026-11-25 11:02:08.754792+05:30	1	Neutral	Uncategorized
1015	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 11:02:08.754792+05:30	2026-11-25 11:02:12.765758+05:30	4	Neutral	Uncategorized
1016	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 11:04:52.758114+05:30	2026-11-25 11:04:54.757437+05:30	1	Neutral	Uncategorized
1017	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 11:04:55.754594+05:30	2026-11-25 11:04:56.760934+05:30	1	Neutral	Uncategorized
1018	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 11:06:54.764295+05:30	2026-11-25 11:06:56.758445+05:30	1	Neutral	Uncategorized
1019	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	Amvion Chat & Workspaces and 2 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 11:06:56.758445+05:30	2026-11-25 11:07:01.757363+05:30	4	Neutral	Uncategorized
1020	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	Unknown Window	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 11:07:01.757363+05:30	2026-11-25 11:07:12.779345+05:30	11	Neutral	Uncategorized
1021	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	emp-agent.exe	Bizmarg SLens Agent - Installation Successful	C:\\Users\\Administrator\\Downloads\\emp-agent.exe	2026-11-25 11:11:44.141098+05:30	2026-11-25 11:11:46.143962+05:30	2	Neutral	Uncategorized
1022	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	explorer.exe	Downloads - File Explorer	C:\\Windows\\explorer.exe	2026-11-25 11:11:46.143962+05:30	2026-11-25 11:11:47.149317+05:30	1	Neutral	Uncategorized
1023	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	explorer.exe	Downloads - File Explorer	C:\\Windows\\explorer.exe	2026-11-25 11:12:59.148869+05:30	2026-11-25 11:13:03.150927+05:30	4	Neutral	Uncategorized
1024	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	explorer.exe	Downloads - File Explorer	C:\\Windows\\explorer.exe	2026-11-25 11:13:10.140847+05:30	2026-11-25 11:13:12.147404+05:30	2	Neutral	Uncategorized
1025	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	explorer.exe	Downloads - File Explorer	C:\\Windows\\explorer.exe	2026-11-25 11:13:19.153566+05:30	2026-11-25 11:13:22.140147+05:30	2	Neutral	Uncategorized
1026	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	explorer.exe	Downloads - File Explorer	C:\\Windows\\explorer.exe	2026-11-25 11:20:02.155475+05:30	2026-11-25 11:20:18.224107+05:30	16	Neutral	Uncategorized
1027	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 11:20:18.224107+05:30	2026-11-25 11:20:48.147813+05:30	29	Neutral	Uncategorized
1028	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 11:20:55.146619+05:30	2026-11-25 11:21:41.168459+05:30	46	Neutral	Uncategorized
1029	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	task_db.py - st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 11:21:41.168459+05:30	2026-11-25 11:21:43.14208+05:30	1	Neutral	Uncategorized
1030	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	redis.py - st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 11:21:43.14208+05:30	2026-11-25 11:21:46.143654+05:30	3	Neutral	Uncategorized
1031	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	database.py - st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 11:21:46.143654+05:30	2026-11-25 11:21:49.15012+05:30	3	Neutral	Uncategorized
1032	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	security.py - st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 11:21:49.15012+05:30	2026-11-25 11:21:51.142508+05:30	1	Neutral	Uncategorized
1033	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	ws_manager.py - st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 11:21:51.142508+05:30	2026-11-25 11:21:54.148379+05:30	3	Neutral	Uncategorized
1034	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	explorer.exe	Downloads - File Explorer	C:\\Windows\\explorer.exe	2026-11-25 11:21:54.148379+05:30	2026-11-25 11:23:09.147348+05:30	74	Neutral	Uncategorized
1035	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Taskmgr.exe	Task Manager	C:\\Windows\\System32\\Taskmgr.exe	2026-11-25 11:23:09.147348+05:30	2026-11-25 11:23:19.151151+05:30	10	Neutral	Uncategorized
1036	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	ws_manager.py - st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 11:23:20.145017+05:30	2026-11-25 11:25:49.155967+05:30	149	Neutral	Uncategorized
1037	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	ws_manager.py - st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 11:25:56.152079+05:30	2026-11-25 11:27:31.14973+05:30	94	Neutral	Uncategorized
1038	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	ws_manager.py - st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 11:32:49.176403+05:30	2026-11-25 11:32:52.141888+05:30	2	Neutral	Uncategorized
1039	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	ws_manager.py - st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 11:37:09.437407+05:30	2026-11-25 11:37:16.419066+05:30	6	Neutral	Uncategorized
1040	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 11:37:16.419066+05:30	2026-11-25 11:37:51.415129+05:30	34	Neutral	Uncategorized
1041	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 11:38:18.419075+05:30	2026-11-25 11:38:20.417648+05:30	1	Neutral	Uncategorized
1042	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 11:42:08.422229+05:30	2026-11-25 11:42:21.451525+05:30	13	Neutral	Uncategorized
1043	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	run.bat - st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 11:42:21.451525+05:30	2026-11-25 11:43:49.415976+05:30	87	Neutral	Uncategorized
1044	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	run.bat - st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 11:44:31.438635+05:30	2026-11-25 11:44:38.42736+05:30	6	Neutral	Uncategorized
1045	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 11:44:38.42736+05:30	2026-11-25 11:45:03.425266+05:30	24	Neutral	Uncategorized
1046	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	start.bat - st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 11:45:03.425266+05:30	2026-11-25 11:45:05.429841+05:30	2	Neutral	Uncategorized
1047	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	run_dev.ps1 - st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 11:45:05.429841+05:30	2026-11-25 11:45:06.441634+05:30	1	Neutral	Uncategorized
1048	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	run.bat - st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 11:45:06.441634+05:30	2026-11-25 11:45:26.440484+05:30	19	Neutral	Uncategorized
1049	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	start.bat - st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 11:45:26.440484+05:30	2026-11-25 11:45:31.423182+05:30	4	Neutral	Uncategorized
1050	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 11:45:32.419155+05:30	2026-11-25 11:45:45.419368+05:30	13	Neutral	Uncategorized
1053	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 11:50:37.489424+05:30	2026-11-25 11:50:48.427788+05:30	10	Neutral	Uncategorized
1054	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	explorer.exe	Unknown Window	C:\\Windows\\explorer.exe	2026-11-25 11:50:48.427788+05:30	2026-11-25 11:50:55.417982+05:30	6	Neutral	Uncategorized
1055	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	WindowsTerminal.exe	Administrator: CloudTorrent - Celery Worker	C:\\Program Files\\WindowsApps\\Microsoft.WindowsTerminal_1.25.3131.0_x64__8wekyb3d8bbwe\\WindowsTerminal.exe	2026-11-25 11:50:55.417982+05:30	2026-11-25 11:51:00.419726+05:30	5	Neutral	Uncategorized
1056	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 11:51:00.419726+05:30	2026-11-25 11:51:03.418455+05:30	2	Neutral	Uncategorized
1057	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	CloudTorrent - Private Cloud Torrent Platform and 3 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 11:51:03.418455+05:30	2026-11-25 11:51:38.421838+05:30	35	Neutral	Uncategorized
1051	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 11:50:28.44596+05:30	2026-11-25 11:50:30.421752+05:30	1	Neutral	Uncategorized
1052	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	PickerHost.exe	Windows Security	C:\\Windows\\System32\\PickerHost.exe	2026-11-25 11:50:30.421752+05:30	2026-11-25 11:50:37.489424+05:30	7	Neutral	Uncategorized
1058	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	CloudTorrent - Private Cloud Torrent Platform and 3 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 11:52:46.425181+05:30	2026-11-25 11:52:48.41683+05:30	1	Neutral	Uncategorized
1059	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	Amvion Chat & Workspaces and 3 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 11:52:48.41683+05:30	2026-11-25 11:52:57.417428+05:30	9	Neutral	Uncategorized
1060	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	ChatGPT: Chat, Work, Create & Code with AI and 3 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 11:52:57.417428+05:30	2026-11-25 11:52:59.412357+05:30	1	Neutral	Uncategorized
1061	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	VDA – Visual Dashboard Analytics and 3 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 11:52:59.412357+05:30	2026-11-25 11:53:01.415548+05:30	2	Neutral	Uncategorized
1062	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	CloudTorrent - Private Cloud Torrent Platform and 3 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 11:53:01.415548+05:30	2026-11-25 11:53:07.423342+05:30	6	Neutral	Uncategorized
1063	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	Open	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 11:53:07.423342+05:30	2026-11-25 11:53:10.419571+05:30	2	Neutral	Uncategorized
1064	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	CloudTorrent - Private Cloud Torrent Platform and 3 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 11:53:10.419571+05:30	2026-11-25 11:53:52.424352+05:30	42	Neutral	Uncategorized
1065	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	CloudTorrent - Private Cloud Torrent Platform and 3 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 11:56:56.418192+05:30	2026-11-25 12:01:30.421429+05:30	274	Neutral	Uncategorized
1066	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	CloudTorrent - Private Cloud Torrent Platform and 3 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 12:02:00.420386+05:30	2026-11-25 12:02:01.426167+05:30	1	Neutral	Uncategorized
1067	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	CloudTorrent - Private Cloud Torrent Platform and 3 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 12:02:05.423242+05:30	2026-11-25 12:03:30.415398+05:30	84	Neutral	Uncategorized
1068	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	ChatGPT: Chat, Work, Create & Code with AI and 3 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 12:03:30.415398+05:30	2026-11-25 12:03:33.413051+05:30	2	Neutral	Uncategorized
1069	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	CloudTorrent - Private Cloud Torrent Platform and 3 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 12:03:33.413051+05:30	2026-11-25 12:03:36.422635+05:30	3	Neutral	Uncategorized
1070	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	CloudTorrent - Private Cloud Torrent Platform and 3 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 12:06:19.42132+05:30	2026-11-25 12:06:36.418647+05:30	16	Neutral	Uncategorized
1071	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	CloudTorrent - Private Cloud Torrent Platform and 3 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 12:06:51.424287+05:30	2026-11-25 12:07:04.493664+05:30	13	Neutral	Uncategorized
1072	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 12:07:04.493664+05:30	2026-11-25 12:08:13.568331+05:30	69	Neutral	Uncategorized
1073	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	CloudTorrent - Private Cloud Torrent Platform and 3 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 12:08:13.568331+05:30	2026-11-25 12:08:15.419811+05:30	1	Neutral	Uncategorized
1074	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 12:08:16.417928+05:30	2026-11-25 12:08:17.431605+05:30	1	Neutral	Uncategorized
1075	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	CloudTorrent - Private Cloud Torrent Platform and 3 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 12:10:11.41314+05:30	2026-11-25 12:10:16.423006+05:30	5	Neutral	Uncategorized
1076	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 12:10:17.418802+05:30	2026-11-25 12:10:22.420508+05:30	5	Neutral	Uncategorized
1077	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	CloudTorrent - Private Cloud Torrent Platform and 3 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 12:10:22.420508+05:30	2026-11-25 12:10:37.435998+05:30	15	Neutral	Uncategorized
1078	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	CloudTorrent - Private Cloud Torrent Platform and 3 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 12:11:06.419195+05:30	2026-11-25 12:11:10.418919+05:30	3	Neutral	Uncategorized
1079	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 12:11:10.418919+05:30	2026-11-25 12:11:11.422842+05:30	1	Neutral	Uncategorized
1080	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	explorer.exe	Task Switching	C:\\Windows\\explorer.exe	2026-11-25 12:12:07.416684+05:30	2026-11-25 12:12:09.416293+05:30	1	Neutral	Uncategorized
1081	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 12:12:09.416293+05:30	2026-11-25 12:12:12.420674+05:30	3	Neutral	Uncategorized
1082	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 12:14:12.419209+05:30	2026-11-25 12:14:16.420302+05:30	4	Neutral	Uncategorized
1083	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 12:20:01.459682+05:30	2026-11-25 12:20:56.418869+05:30	54	Neutral	Uncategorized
1084	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 12:21:19.420194+05:30	2026-11-25 12:21:21.425117+05:30	2	Neutral	Uncategorized
1085	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	Visual Studio Code	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 12:21:21.425117+05:30	2026-11-25 12:21:23.422453+05:30	1	Neutral	Uncategorized
1086	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 12:21:23.422453+05:30	2026-11-25 12:21:33.412438+05:30	9	Neutral	Uncategorized
1087	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	Antigravity Settings - st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 12:21:33.412438+05:30	2026-11-25 12:22:41.539525+05:30	68	Neutral	Uncategorized
1088	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	CloudTorrent - Private Cloud Torrent Platform and 3 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 12:22:41.539525+05:30	2026-11-25 12:23:13.419265+05:30	31	Neutral	Uncategorized
1089	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	Antigravity Settings - st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 12:23:13.419265+05:30	2026-11-25 12:23:16.419199+05:30	2	Neutral	Uncategorized
1090	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	Antigravity Settings - st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 12:25:02.487956+05:30	2026-11-25 12:25:04.418569+05:30	1	Neutral	Uncategorized
1091	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	Visual Studio Code	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 12:25:04.418569+05:30	2026-11-25 12:25:06.444274+05:30	2	Neutral	Uncategorized
1092	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	Antigravity Settings - st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 12:27:55.448693+05:30	2026-11-25 12:28:06.419172+05:30	10	Neutral	Uncategorized
1093	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 12:28:06.419172+05:30	2026-11-25 12:28:10.423463+05:30	4	Neutral	Uncategorized
1094	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	Antigravity Settings - st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 12:28:10.423463+05:30	2026-11-25 12:28:27.428478+05:30	17	Neutral	Uncategorized
1095	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	CloudTorrent - Private Cloud Torrent Platform and 3 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 12:28:27.428478+05:30	2026-11-25 12:28:57.428566+05:30	30	Neutral	Uncategorized
1096	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	New tab and 4 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 12:28:57.428566+05:30	2026-11-25 12:29:01.453032+05:30	4	Neutral	Uncategorized
1097	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	GitHub and 4 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 12:29:01.453032+05:30	2026-11-25 12:29:03.423927+05:30	1	Neutral	Uncategorized
1098	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	CloudTorrent - Private Cloud Torrent Platform and 4 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 12:29:03.423927+05:30	2026-11-25 12:29:53.436178+05:30	50	Neutral	Uncategorized
1099	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	Antigravity Settings - st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 12:29:53.436178+05:30	2026-11-25 12:29:56.414493+05:30	2	Neutral	Uncategorized
1100	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	Antigravity Settings - st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 12:37:04.415274+05:30	2026-11-25 12:38:46.417945+05:30	102	Neutral	Uncategorized
1101	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	CloudTorrent - Private Cloud Torrent Platform and 4 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 12:40:40.420941+05:30	2026-11-25 12:40:47.420427+05:30	6	Neutral	Uncategorized
1102	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	CloudTorrent - Private Cloud Torrent Platform and 4 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 12:44:03.420821+05:30	2026-11-25 12:44:45.420943+05:30	42	Neutral	Uncategorized
1103	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	GitHub and 4 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 12:44:45.420943+05:30	2026-11-25 12:44:49.416808+05:30	3	Neutral	Uncategorized
1104	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	ChatGPT: Chat, Work, Create & Code with AI and 4 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 12:44:49.416808+05:30	2026-11-25 12:44:57.413297+05:30	7	Neutral	Uncategorized
1105	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	ChatGPT: Chat, Work, Create & Code with AI and 4 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 12:45:49.422145+05:30	2026-11-25 12:45:50.435293+05:30	1	Neutral	Uncategorized
1106	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	Antigravity Settings - st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 12:45:50.435293+05:30	2026-11-25 12:46:08.421164+05:30	17	Neutral	Uncategorized
1107	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 12:46:08.421164+05:30	2026-11-25 12:46:10.421849+05:30	2	Neutral	Uncategorized
1108	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 14:11:09.413307+05:30	2026-11-25 14:11:16.414246+05:30	7	Neutral	Uncategorized
1109	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	Antigravity Settings - st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 14:11:16.414246+05:30	2026-11-25 14:12:08.418596+05:30	52	Neutral	Uncategorized
1110	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	ChatGPT: Chat, Work, Create & Code with AI and 4 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 14:12:08.418596+05:30	2026-11-25 14:12:09.428797+05:30	1	Neutral	Uncategorized
1111	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	Antigravity Settings - st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 14:25:20.488471+05:30	2026-11-25 14:26:52.421505+05:30	91	Neutral	Uncategorized
1112	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 14:26:52.421505+05:30	2026-11-25 14:26:54.428441+05:30	2	Neutral	Uncategorized
1113	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 14:36:37.4481+05:30	2026-11-25 14:36:59.422546+05:30	21	Neutral	Uncategorized
1114	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 14:37:08.425801+05:30	2026-11-25 14:38:21.412125+05:30	72	Neutral	Uncategorized
1115	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	ChatGPT: Chat, Work, Create & Code with AI and 4 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 14:38:21.412125+05:30	2026-11-25 14:38:29.431725+05:30	8	Neutral	Uncategorized
1116	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	GitHub and 2 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 14:38:30.428921+05:30	2026-11-25 14:38:36.426948+05:30	5	Neutral	Uncategorized
1117	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	Repositories and 2 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 14:38:36.426948+05:30	2026-11-25 14:38:40.412221+05:30	3	Neutral	Uncategorized
1118	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	New repository and 2 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 14:38:40.412221+05:30	2026-11-25 14:39:24.598948+05:30	44	Neutral	Uncategorized
1119	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	JerowinRicky/torrent2cloud: Download torrent file and provide direct download link and 2 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 14:39:24.598948+05:30	2026-11-25 14:39:28.426652+05:30	3	Neutral	Uncategorized
1120	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 14:39:29.412419+05:30	2026-11-25 14:39:59.42233+05:30	30	Neutral	Uncategorized
1121	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	JerowinRicky/torrent2cloud: Download torrent file and provide direct download link and 2 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 14:39:59.42233+05:30	2026-11-25 14:40:00.445518+05:30	1	Neutral	Uncategorized
1122	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	New tab and 3 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 14:40:00.445518+05:30	2026-11-25 14:40:02.424354+05:30	1	Neutral	Uncategorized
1123	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	Seize Flow - TMS and 3 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 14:40:02.424354+05:30	2026-11-25 14:40:50.423536+05:30	47	Neutral	Uncategorized
1124	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	JerowinRicky/torrent2cloud: Download torrent file and provide direct download link and 3 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 14:40:50.423536+05:30	2026-11-25 14:40:55.424708+05:30	5	Neutral	Uncategorized
1125	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	Your profile and 3 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 14:40:55.424708+05:30	2026-11-25 14:41:00.421912+05:30	4	Neutral	Uncategorized
1126	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	GitHub Apps and 3 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 14:41:00.421912+05:30	2026-11-25 14:41:03.429094+05:30	3	Neutral	Uncategorized
1127	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	Fine-grained Personal Access Tokens and 3 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 14:41:03.429094+05:30	2026-11-25 14:41:06.417988+05:30	2	Neutral	Uncategorized
1128	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	Confirm access and 3 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 14:41:06.417988+05:30	2026-11-25 14:41:24.418256+05:30	18	Neutral	Uncategorized
1129	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	New Fine-grained Personal Access Token and 3 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 14:41:24.418256+05:30	2026-11-25 14:42:20.412942+05:30	55	Neutral	Uncategorized
1130	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	Fine-grained Personal Access Tokens and 3 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 14:42:20.412942+05:30	2026-11-25 14:42:22.425837+05:30	2	Neutral	Uncategorized
1131	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	Seize Flow - TMS and 3 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 14:42:22.425837+05:30	2026-11-25 14:42:27.417512+05:30	4	Neutral	Uncategorized
1132	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	Fine-grained Personal Access Tokens and 3 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 14:42:27.417512+05:30	2026-11-25 14:42:28.473535+05:30	1	Neutral	Uncategorized
1133	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 14:42:28.473535+05:30	2026-11-25 14:42:34.422405+05:30	5	Neutral	Uncategorized
1134	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 14:45:03.419878+05:30	2026-11-25 14:46:18.418443+05:30	74	Neutral	Uncategorized
1135	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 14:47:11.514377+05:30	2026-11-25 14:47:15.421633+05:30	3	Neutral	Uncategorized
1136	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	Fine-grained Personal Access Tokens and 3 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 14:47:15.421633+05:30	2026-11-25 14:47:16.425697+05:30	1	Neutral	Uncategorized
1137	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	Amvion Chat & Workspaces and 3 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 14:47:16.425697+05:30	2026-11-25 14:48:08.412278+05:30	51	Neutral	Uncategorized
1138	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	Open	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 14:48:08.412278+05:30	2026-11-25 14:48:18.447975+05:30	10	Neutral	Uncategorized
1139	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	Amvion Chat & Workspaces and 3 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 14:48:18.447975+05:30	2026-11-25 14:48:28.422202+05:30	9	Neutral	Uncategorized
1140	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	Fine-grained Personal Access Tokens and 3 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 14:48:29.42026+05:30	2026-11-25 14:48:32.464319+05:30	3	Neutral	Uncategorized
1141	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 14:48:32.464319+05:30	2026-11-25 14:48:34.422181+05:30	1	Neutral	Uncategorized
1142	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	Fine-grained Personal Access Tokens and 3 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 14:48:34.422181+05:30	2026-11-25 14:48:37.422119+05:30	2	Neutral	Uncategorized
1143	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	Fine-grained Personal Access Tokens and 3 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 14:49:27.42354+05:30	2026-11-25 14:49:29.415086+05:30	1	Neutral	Uncategorized
1144	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	Seize Flow - TMS and 3 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 14:49:29.415086+05:30	2026-11-25 14:49:32.427279+05:30	3	Neutral	Uncategorized
1145	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	New tab and 4 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 14:49:32.427279+05:30	2026-11-25 14:49:42.465716+05:30	10	Neutral	Uncategorized
1146	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	SLens EMP Console and 4 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 14:49:42.465716+05:30	2026-11-25 14:51:10.417969+05:30	87	Neutral	Uncategorized
1147	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	explorer.exe	Task Switching	C:\\Windows\\explorer.exe	2026-11-25 14:51:11.416592+05:30	2026-11-25 14:51:13.428369+05:30	2	Neutral	Uncategorized
1148	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 14:51:13.428369+05:30	2026-11-25 14:51:15.419291+05:30	1	Neutral	Uncategorized
1149	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	SLens EMP Console and 4 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 14:51:30.412022+05:30	2026-11-25 14:51:34.41946+05:30	4	Neutral	Uncategorized
1150	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	SLens EMP Console and 4 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 14:51:43.421122+05:30	2026-11-25 14:52:03.423998+05:30	20	Neutral	Uncategorized
1151	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 14:52:03.423998+05:30	2026-11-25 14:52:06.417861+05:30	2	Neutral	Uncategorized
1152	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	SLens EMP Console and 4 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 14:52:06.417861+05:30	2026-11-25 14:52:08.423783+05:30	2	Neutral	Uncategorized
1153	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	SLens EMP Console and 4 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 14:52:25.424113+05:30	2026-11-25 14:52:29.469712+05:30	4	Neutral	Uncategorized
1154	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 14:52:29.469712+05:30	2026-11-25 14:52:32.41726+05:30	2	Neutral	Uncategorized
1155	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	SLens EMP Console and 4 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 14:52:32.41726+05:30	2026-11-25 14:52:34.420411+05:30	2	Neutral	Uncategorized
1156	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	SLens EMP Console and 4 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 14:52:49.417104+05:30	2026-11-25 14:53:05.420805+05:30	16	Neutral	Uncategorized
1157	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	SLens EMP Console and 4 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 14:53:14.41324+05:30	2026-11-25 14:53:18.418083+05:30	4	Neutral	Uncategorized
1158	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 14:53:18.418083+05:30	2026-11-25 14:53:20.4244+05:30	2	Neutral	Uncategorized
1159	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	SLens EMP Console and 4 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 14:53:20.4244+05:30	2026-11-25 14:53:21.425749+05:30	1	Neutral	Uncategorized
1160	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	SLens EMP Console and 4 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 14:55:43.417799+05:30	2026-11-25 14:58:38.41643+05:30	174	Productive	Uncategorized
1163	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 14:59:41.467377+05:30	2026-11-25 15:02:49.41268+05:30	187	Productive	Uncategorized
1164	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	SLens EMP Console and 4 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 15:02:49.41268+05:30	2026-11-25 15:02:50.419519+05:30	1	Productive	Uncategorized
1173	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	SLens EMP Console and 4 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 15:07:24.418777+05:30	2026-11-25 15:08:58.412595+05:30	93	Productive	Uncategorized
1174	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 15:08:58.412595+05:30	2026-11-25 15:09:02.41824+05:30	4	Productive	Uncategorized
1180	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	SAMPAT Console and 3 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 15:12:50.41955+05:30	2026-11-25 15:15:33.41743+05:30	162	Productive	Uncategorized
1181	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	SAMPAT Console and 3 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 15:15:41.414508+05:30	2026-11-25 15:15:43.422581+05:30	2	Productive	Uncategorized
1161	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	SLens EMP Console and 4 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 14:59:02.416607+05:30	2026-11-25 14:59:05.422823+05:30	3	Productive	Uncategorized
1162	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	SLens EMP Console and 4 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 14:59:39.424439+05:30	2026-11-25 14:59:41.467377+05:30	2	Productive	Uncategorized
1165	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	Amvion Chat & Workspaces and 4 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 15:02:50.419519+05:30	2026-11-25 15:04:47.432319+05:30	117	Productive	Uncategorized
1166	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	New tab and 5 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 15:04:47.432319+05:30	2026-11-25 15:04:53.411913+05:30	5	Productive	Uncategorized
1167	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	Amvion Chat & Workspaces and 4 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 15:04:53.411913+05:30	2026-11-25 15:05:38.434878+05:30	45	Productive	Uncategorized
1168	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	Settings and 5 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 15:05:38.434878+05:30	2026-11-25 15:05:44.425486+05:30	5	Productive	Uncategorized
1169	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	CredentialUIBroker.exe	Windows Security	C:\\Windows\\System32\\CredentialUIBroker.exe	2026-11-25 15:05:44.425486+05:30	2026-11-25 15:05:50.424467+05:30	5	Neutral	Uncategorized
1170	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	Settings and 5 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 15:05:50.424467+05:30	2026-11-25 15:06:02.431164+05:30	12	Productive	Uncategorized
1171	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	Amvion Chat & Workspaces and 4 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 15:06:02.431164+05:30	2026-11-25 15:07:00.423778+05:30	57	Productive	Uncategorized
1172	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	SLens EMP Console and 4 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 15:07:00.423778+05:30	2026-11-25 15:07:03.428638+05:30	3	Productive	Uncategorized
1175	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 15:09:08.44922+05:30	2026-11-25 15:11:30.419448+05:30	141	Productive	Uncategorized
1176	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	SLens EMP Console and 4 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 15:11:34.482858+05:30	2026-11-25 15:12:01.423194+05:30	26	Productive	Uncategorized
1177	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	Code.exe	st_torrent - Visual Studio Code [Administrator]	C:\\Users\\Administrator\\AppData\\Local\\Programs\\Microsoft VS Code\\Code.exe	2026-11-25 15:12:06.515341+05:30	2026-11-25 15:12:10.411837+05:30	3	Productive	Uncategorized
1178	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	SLens EMP Console and 4 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 15:12:10.411837+05:30	2026-11-25 15:12:17.422241+05:30	7	Productive	Uncategorized
1179	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	SLens EMP Console and 3 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 15:12:17.422241+05:30	2026-11-25 15:12:24.416813+05:30	6	Productive	Uncategorized
1182	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	VDA – Visual Dashboard Analytics and 3 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 15:15:44.421731+05:30	2026-11-25 15:15:46.420682+05:30	1	Productive	Uncategorized
1183	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	SAMPAT Console and 3 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 15:15:46.420682+05:30	2026-11-25 15:15:48.442022+05:30	2	Productive	Uncategorized
1184	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	SAMPAT Console and 3 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 15:16:02.425658+05:30	2026-11-25 15:16:06.413758+05:30	3	Productive	Uncategorized
1185	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	SAMPAT Console and 3 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 15:18:08.417288+05:30	2026-11-25 15:18:17.418699+05:30	9	Productive	Uncategorized
1186	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	msedge.exe	SAMPAT Console and 3 more pages - Profile 1 - Microsoft​ Edge	C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe	2026-11-25 15:18:22.42126+05:30	2026-11-25 15:21:35.427807+05:30	193	Productive	Uncategorized
\.


--
-- Data for Name: audit_logs; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.audit_logs (id, user_id, action, entity_affected, details, ip_address, "timestamp") FROM stdin;
1	a8d0e6ce-3f30-4d63-ac79-26073832e94e	USER_LOGIN	User	{"email": "sibi@seizetechnologies.com", "user_agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36"}	127.0.0.1	2026-11-17 12:21:05.470788+05:30
2	f7435b23-770c-4444-8b90-eee5ff4645bf	USER_LOGIN	User	{"email": "admin@acme.com", "user_agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36"}	127.0.0.1	2026-11-17 12:21:51.028286+05:30
3	f7435b23-770c-4444-8b90-eee5ff4645bf	USER_LOGIN	User	{"email": "admin@acme.com", "user_agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36"}	127.0.0.1	2026-11-17 14:02:21.988365+05:30
4	f7435b23-770c-4444-8b90-eee5ff4645bf	DEVICE_BLOCKED	Device	{"device_id": "acdec274-0041-4d9c-a441-23aa65f6f558", "hostname": "Santhosh"}	127.0.0.1	2026-11-17 14:39:11.705727+05:30
5	f7435b23-770c-4444-8b90-eee5ff4645bf	DEVICE_APPROVED	Device	{"device_id": "acdec274-0041-4d9c-a441-23aa65f6f558", "hostname": "Santhosh", "policy_id": "5eaf3943-bf53-4d2a-ae02-634537356e08"}	127.0.0.1	2026-11-17 14:39:23.667984+05:30
6	f7435b23-770c-4444-8b90-eee5ff4645bf	USER_LOGIN	User	{"email": "admin@acme.com", "user_agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36"}	127.0.0.1	2026-11-17 15:21:29.089684+05:30
7	e89a37ab-5397-4c64-ab5e-82da72c25325	USER_LOGIN	User	{"email": "test@test.com", "user_agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36"}	127.0.0.1	2026-11-17 15:22:12.488362+05:30
8	f7435b23-770c-4444-8b90-eee5ff4645bf	USER_LOGIN	User	{"email": "admin@acme.com", "user_agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36"}	127.0.0.1	2026-11-17 15:22:25.329235+05:30
9	f7435b23-770c-4444-8b90-eee5ff4645bf	USER_CREATED	User	{"new_user_email": "training1@amvionlabs.com", "role": "SuperAdmin"}	127.0.0.1	2026-11-17 15:23:13.77594+05:30
10	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	USER_LOGIN	User	{"email": "training1@amvionlabs.com", "user_agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36"}	127.0.0.1	2026-11-17 15:23:30.551957+05:30
11	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	USER_LOGIN	User	{"email": "training1@amvionlabs.com", "user_agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36"}	127.0.0.1	2026-11-17 16:28:37.482782+05:30
12	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	USER_CREATED	User	{"new_user_email": "webdeveloper1@amvionlabs.com", "role": "Admin"}	127.0.0.1	2026-11-17 16:48:09.518518+05:30
13	1441fd94-953f-4c4e-8abf-ed87602868c3	USER_LOGIN	User	{"email": "webdeveloper1@amvionlabs.com", "user_agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36"}	127.0.0.1	2026-11-17 16:48:17.483826+05:30
14	1441fd94-953f-4c4e-8abf-ed87602868c3	USER_CREATED	User	{"new_user_email": "santhosh@observelite.com", "role": "Employee"}	127.0.0.1	2026-11-17 16:49:47.876816+05:30
15	bc5f86c0-5a6f-4193-9e52-befc3fea8828	USER_LOGIN	User	{"email": "santhosh@observelite.com", "user_agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36"}	127.0.0.1	2026-11-17 16:49:55.978108+05:30
16	1441fd94-953f-4c4e-8abf-ed87602868c3	USER_LOGIN	User	{"email": "webdeveloper1@amvionlabs.com", "user_agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36"}	127.0.0.1	2026-11-17 16:51:24.768982+05:30
17	1441fd94-953f-4c4e-8abf-ed87602868c3	USER_LOGIN	User	{"email": "webdeveloper1@amvionlabs.com", "user_agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36"}	127.0.0.1	2026-11-17 17:19:34.026448+05:30
18	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	USER_LOGIN	User	{"email": "training1@amvionlabs.com", "user_agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36"}	127.0.0.1	2026-11-17 17:45:42.045899+05:30
19	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	USER_LOGIN	User	{"email": "training1@amvionlabs.com", "user_agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36"}	127.0.0.1	2026-11-17 17:45:44.498564+05:30
20	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	USER_LOGIN	User	{"email": "training1@amvionlabs.com", "user_agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36"}	127.0.0.1	2026-11-17 17:45:51.438869+05:30
21	1441fd94-953f-4c4e-8abf-ed87602868c3	USER_LOGIN	User	{"email": "webdeveloper1@amvionlabs.com", "user_agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36"}	127.0.0.1	2026-11-18 08:41:22.064431+05:30
22	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	USER_LOGIN	User	{"email": "training1@amvionlabs.com", "user_agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36"}	127.0.0.1	2026-11-18 08:49:11.199994+05:30
23	1441fd94-953f-4c4e-8abf-ed87602868c3	USER_LOGIN	User	{"email": "webdeveloper1@amvionlabs.com", "user_agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36"}	127.0.0.1	2026-11-18 09:45:34.195904+05:30
24	1441fd94-953f-4c4e-8abf-ed87602868c3	USER_LOGIN	User	{"email": "webdeveloper1@amvionlabs.com", "user_agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36"}	127.0.0.1	2026-11-18 11:38:18.873086+05:30
25	1441fd94-953f-4c4e-8abf-ed87602868c3	USER_LOGIN	User	{"email": "webdeveloper1@amvionlabs.com", "user_agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36"}	127.0.0.1	2026-11-18 15:48:23.943266+05:30
26	1441fd94-953f-4c4e-8abf-ed87602868c3	USER_LOGIN	User	{"email": "webdeveloper1@amvionlabs.com", "user_agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36"}	127.0.0.1	2026-11-19 08:48:27.04924+05:30
27	1441fd94-953f-4c4e-8abf-ed87602868c3	DEVICE_APPROVED	Device	{"device_id": "100c6b6a-1cf8-46c6-b71a-7d46ee8c922e", "hostname": "Santhosh", "policy_id": null}	127.0.0.1	2026-11-19 08:55:09.796451+05:30
28	1441fd94-953f-4c4e-8abf-ed87602868c3	DEVICE_BLOCKED	Device	{"device_id": "100c6b6a-1cf8-46c6-b71a-7d46ee8c922e", "hostname": "Santhosh"}	127.0.0.1	2026-11-19 08:58:45.316782+05:30
29	1441fd94-953f-4c4e-8abf-ed87602868c3	DEVICE_APPROVED	Device	{"device_id": "100c6b6a-1cf8-46c6-b71a-7d46ee8c922e", "hostname": "Santhosh", "policy_id": null}	127.0.0.1	2026-11-19 08:58:53.753275+05:30
30	1441fd94-953f-4c4e-8abf-ed87602868c3	DEVICE_BLOCKED	Device	{"device_id": "f48c33d7-1444-4790-bb55-d7c3f93ce4af", "hostname": "Ricky"}	127.0.0.1	2026-11-19 08:59:55.902228+05:30
31	1441fd94-953f-4c4e-8abf-ed87602868c3	DEVICE_BLOCKED	Device	{"device_id": "2ac8a959-c72d-418f-9a26-60c58c6b0ef1", "hostname": "Santhosh"}	127.0.0.1	2026-11-19 08:59:58.04866+05:30
32	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	USER_LOGIN	User	{"email": "training1@amvionlabs.com", "user_agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36"}	127.0.0.1	2026-11-19 09:08:14.582838+05:30
33	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	DEVICE_DELETED	Device	{"device_id": "f48c33d7-1444-4790-bb55-d7c3f93ce4af", "hostname": "Ricky"}	127.0.0.1	2026-11-19 09:54:06.032763+05:30
34	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	DEVICE_DELETED	Device	{"device_id": "2ac8a959-c72d-418f-9a26-60c58c6b0ef1", "hostname": "Santhosh"}	127.0.0.1	2026-11-19 09:54:10.384034+05:30
35	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	DEVICE_DELETED	Device	{"device_id": "100c6b6a-1cf8-46c6-b71a-7d46ee8c922e", "hostname": "Santhosh"}	127.0.0.1	2026-11-19 09:54:13.830031+05:30
36	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	DEVICE_DELETED	Device	{"device_id": "63f61850-7231-45e1-a80f-32ac9ee6a0b4", "hostname": "Ricky"}	127.0.0.1	2026-11-19 09:54:16.411563+05:30
37	1441fd94-953f-4c4e-8abf-ed87602868c3	USER_LOGIN	User	{"email": "webdeveloper1@amvionlabs.com", "user_agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36"}	127.0.0.1	2026-11-19 11:03:58.29449+05:30
38	1441fd94-953f-4c4e-8abf-ed87602868c3	USER_LOGIN	User	{"email": "webdeveloper1@amvionlabs.com", "user_agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36"}	127.0.0.1	2026-11-19 12:06:36.431588+05:30
43	1441fd94-953f-4c4e-8abf-ed87602868c3	DEVICE_APPROVED	Device	{"device_id": "100c6b6a-1cf8-46c6-b71a-7d46ee8c922e", "hostname": "Santhosh", "policy_id": null}	127.0.0.1	2026-11-19 12:24:30.861726+05:30
44	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	USER_LOGIN	User	{"email": "training1@amvionlabs.com", "user_agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36"}	127.0.0.1	2026-11-19 12:49:29.068925+05:30
45	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	DEVICE_POLICY_UPDATED	Device	{"device_id": "100c6b6a-1cf8-46c6-b71a-7d46ee8c922e", "hostname": "Santhosh", "policy_id": "67170472-1e72-43ce-a666-e803ca6b81ef"}	127.0.0.1	2026-11-19 13:05:05.609328+05:30
46	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	USER_LOGIN	User	{"email": "training1@amvionlabs.com", "user_agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36"}	127.0.0.1	2026-11-19 13:52:02.251831+05:30
47	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	USER_LOGIN	User	{"email": "training1@amvionlabs.com", "user_agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36"}	127.0.0.1	2026-11-19 14:45:14.273373+05:30
48	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	DEVICE_TEAM_CREATED	Team	{"team_id": "3bd211f0-b0ec-4dce-9024-abb93440133b", "name": "Digital Marketing", "policy_id": "67170472-1e72-43ce-a666-e803ca6b81ef"}	127.0.0.1	2026-11-19 14:46:38.91627+05:30
49	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	DEVICE_TEAM_DELETED	Team	{"team_id": "7edf2997-3a5f-4770-8d16-7021899ac7d6"}	127.0.0.1	2026-11-19 14:47:23.017664+05:30
50	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	DEVICE_TEAM_CREATED	Team	{"team_id": "ccd4afaa-0356-4087-b72c-32c9b21af753", "name": "Development", "policy_id": "0a124ee3-fb86-4997-a6e1-64a17c0cdc69"}	127.0.0.1	2026-11-19 14:47:40.740229+05:30
51	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	USER_LOGIN	User	{"email": "training1@amvionlabs.com", "user_agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36"}	127.0.0.1	2026-11-19 16:21:49.95814+05:30
52	1441fd94-953f-4c4e-8abf-ed87602868c3	USER_LOGIN	User	{"email": "webdeveloper1@amvionlabs.com", "user_agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36"}	127.0.0.1	2026-11-19 16:22:53.803889+05:30
53	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	USER_LOGIN	User	{"email": "training1@amvionlabs.com", "user_agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36"}	127.0.0.1	2026-11-24 16:39:49.402265+05:30
54	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	USER_LOGIN	User	{"email": "training1@amvionlabs.com", "user_agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36"}	127.0.0.1	2026-11-25 09:14:19.75318+05:30
55	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	USER_LOGIN	User	{"email": "training1@amvionlabs.com", "user_agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36"}	127.0.0.1	2026-11-25 10:37:46.795802+05:30
56	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	USER_LOGIN	User	{"email": "training1@amvionlabs.com", "user_agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36"}	192.168.1.166	2026-11-25 11:19:48.03998+05:30
57	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	USER_LOGIN	User	{"email": "training1@amvionlabs.com", "user_agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36"}	192.168.1.108	2026-11-25 11:38:27.564815+05:30
58	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	USER_LOGIN	User	{"email": "training1@amvionlabs.com", "user_agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36"}	192.168.1.108	2026-11-25 11:44:22.060076+05:30
59	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	DEVICE_POLICY_UPDATED	Device	{"device_id": "100c6b6a-1cf8-46c6-b71a-7d46ee8c922e", "hostname": "Santhosh", "policy_id": "67170472-1e72-43ce-a666-e803ca6b81ef"}	192.168.1.108	2026-11-25 11:46:52.095902+05:30
60	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	USER_LOGIN	User	{"email": "training1@amvionlabs.com", "user_agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36"}	192.168.1.108	2026-11-25 12:44:29.234604+05:30
61	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	USER_LOGIN	User	{"email": "training1@amvionlabs.com", "user_agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36 Edg/157.0.0.0"}	192.168.1.176	2026-11-25 14:50:00.802605+05:30
\.


--
-- Data for Name: browser_logs; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.browser_logs (id, device_id, user_identity, browser_name, url, domain, page_title, start_time, end_time, duration_seconds, productivity_status, category) FROM stdin;
\.


--
-- Data for Name: custom_roles; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.custom_roles (id, organization_id, name, description, permissions, created_at, updated_at) FROM stdin;
a931b5fe-3de3-4e9d-a543-27fae9ae6409	48faac51-30a1-4b06-ae24-a934477baeb3	Master	Giving full access	{"view_logs": true, "view_alerts": true, "manage_users": true, "view_devices": true, "block_devices": true, "view_policies": true, "export_reports": true, "resolve_alerts": true, "approve_devices": true, "manage_policies": true, "view_audit_logs": true, "view_screenshots": true}	2026-08-07 10:14:15.388843+05:30	2026-08-07 10:14:15.388843+05:30
\.


--
-- Data for Name: departments; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.departments (id, organization_id, name, created_at) FROM stdin;
6d119c7c-6b68-4533-a59e-610910b065d3	48faac51-30a1-4b06-ae24-a934477baeb3	Engineering	2026-07-30 11:04:01.626961+05:30
\.


--
-- Data for Name: device_status; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.device_status (device_id, is_online, last_seen_at, "current_user", cpu_usage_percent, ram_usage_percent, disk_usage_percent, public_ip) FROM stdin;
acdec274-0041-4d9c-a441-23aa65f6f558	f	2026-08-06 10:41:26.628976+05:30	santh	50.71199417114258	82.23304748535156	0	127.0.0.1
dd566c5a-0c9a-427b-9095-f35b8c101834	f	2026-08-06 19:48:11.558173+05:30	Prasanth	19.079269409179688	84.16358184814453	0	127.0.0.1
f48c33d7-1444-4790-bb55-d7c3f93ce4af	f	2026-08-07 10:30:31.273769+05:30	Administrator	19.13568115234375	63.9021110534668	0	127.0.0.1
2ac8a959-c72d-418f-9a26-60c58c6b0ef1	f	2026-08-18 12:13:01.706546+05:30	santh	10.193023681640625	72.90151977539062	93.30840301513672	192.168.1.124
63f61850-7231-45e1-a80f-32ac9ee6a0b4	f	2026-11-18 16:44:33.289492+05:30	\N	\N	\N	\N	\N
100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	t	2026-11-25 15:29:27.970581+05:30	Administrator	18.43238067626953	58.65983200073242	60.22550964355469	192.168.1.176
\.


--
-- Data for Name: devices; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.devices (id, organization_id, policy_id, hostname, os_family, os_version, cpu_model, ram_bytes, mac_address, agent_version, status, created_at, updated_at, custom_user_name, team_id) FROM stdin;
dd566c5a-0c9a-427b-9095-f35b8c101834	48faac51-30a1-4b06-ae24-a934477baeb3	5eaf3943-bf53-4d2a-ae02-634537356e08	Harish	Windows	11 (26200)	11th Gen Intel(R) Core(TM) i5-1145G7 @ 2.60GHz	34024419328	00:15:5D:01:10:A2	1.0.0	Approved	2026-08-06 11:55:15.596002+05:30	2026-08-06 12:16:12.114016+05:30	\N	\N
acdec274-0041-4d9c-a441-23aa65f6f558	48faac51-30a1-4b06-ae24-a934477baeb3	5eaf3943-bf53-4d2a-ae02-634537356e08	Santhosh	Windows	11 (26200)	AMD Ryzen 5 5500U with Radeon Graphics	7866454016	00:15:5D:01:10:A2	1.0.0	Approved	2026-08-05 17:20:15.041528+05:30	2026-11-17 14:39:23.667984+05:30	\N	\N
f48c33d7-1444-4790-bb55-d7c3f93ce4af	2abb8ee0-aad5-480f-a1cc-6f05d67ca3a4	0a124ee3-fb86-4997-a6e1-64a17c0cdc69	Ricky	Windows	11 (26200)	Intel(R) Core(TM) i5-8265U CPU @ 1.60GHz	17019375616	00:15:5D:01:10:A2	1.0.0	Deleted	2026-08-06 17:42:53.146039+05:30	2026-11-19 09:54:05.990085+05:30	Ricky	\N
2ac8a959-c72d-418f-9a26-60c58c6b0ef1	2abb8ee0-aad5-480f-a1cc-6f05d67ca3a4	\N	Santhosh	Windows	Windows 11 Home Single Language	AMD Ryzen 5 5500U with Radeon Graphics	7866454016	48:e7:da:36:cb:c1	1.0.0	Deleted	2026-08-18 11:46:27.672712+05:30	2026-11-19 09:54:10.365049+05:30	\N	\N
63f61850-7231-45e1-a80f-32ac9ee6a0b4	2abb8ee0-aad5-480f-a1cc-6f05d67ca3a4	\N	Ricky	Windows	Windows 11 Pro	Intel(R) Core(TM) i5-8265U CPU @ 1.60GHz	17019375616	e4:5e:37:96:b7:25	1.0.0	Deleted	2026-11-18 16:44:33.237791+05:30	2026-11-19 09:54:16.395252+05:30	\N	\N
100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2abb8ee0-aad5-480f-a1cc-6f05d67ca3a4	67170472-1e72-43ce-a666-e803ca6b81ef	Santhosh	Windows	Windows 11 Pro	QEMU Virtual CPU version 2.5+	10666549248	bc:24:11:f3:d1:69	1.0.0	Approved	2026-11-19 08:54:41.02289+05:30	2026-11-25 11:46:52.083238+05:30	\N	ccd4afaa-0356-4087-b72c-32c9b21af753
\.


--
-- Data for Name: heartbeats; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.heartbeats (id, device_id, "timestamp", cpu_usage, ram_usage, disk_usage, active_user, network_ip) FROM stdin;
1	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 17:26:52.926061+05:30	73.00440979003906	84.3572998046875	0	Prasanth	127.0.0.1
2	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 17:27:03.270735+05:30	70.4725112915039	84.42176818847656	0	Prasanth	127.0.0.1
3	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 17:27:53.054673+05:30	24.116981506347656	85.8342056274414	0	Prasanth	127.0.0.1
4	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 17:28:03.429775+05:30	26.82929229736328	85.47904205322266	0	Prasanth	127.0.0.1
5	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 17:28:53.212465+05:30	27.12097930908203	84.68053436279297	0	Prasanth	127.0.0.1
6	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 17:29:03.53497+05:30	25.143409729003906	84.63185119628906	0	Prasanth	127.0.0.1
7	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 17:29:53.905273+05:30	17.39746856689453	85.02277374267578	0	Prasanth	127.0.0.1
8	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 17:30:03.669976+05:30	17.504554748535156	85.1155014038086	0	Prasanth	127.0.0.1
9	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 17:30:54.120619+05:30	18.111679077148438	85.96617889404297	0	Prasanth	127.0.0.1
10	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 17:31:03.82934+05:30	18.049575805664062	85.9489974975586	0	Prasanth	127.0.0.1
11	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 17:31:54.281299+05:30	16.338058471679688	85.66375732421875	0	Prasanth	127.0.0.1
12	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 17:32:03.92661+05:30	17.03832244873047	86.10565185546875	0	Prasanth	127.0.0.1
13	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 17:32:54.476716+05:30	17.82635498046875	85.18968963623047	0	Prasanth	127.0.0.1
14	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 17:33:04.002791+05:30	17.138999938964844	85.17100524902344	0	Prasanth	127.0.0.1
15	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 17:33:54.629576+05:30	20.903831481933594	81.53639221191406	0	Prasanth	127.0.0.1
16	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 17:34:04.139946+05:30	20.9368896484375	81.68006896972656	0	Prasanth	127.0.0.1
17	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 17:34:54.825509+05:30	16.21910858154297	82.17591857910156	0	Prasanth	127.0.0.1
18	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 17:35:04.283495+05:30	16.204994201660156	82.26864624023438	0	Prasanth	127.0.0.1
19	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 17:35:54.913017+05:30	18.095062255859375	84.63397979736328	0	Prasanth	127.0.0.1
20	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 17:36:04.401932+05:30	19.036788940429688	86.57208251953125	0	Prasanth	127.0.0.1
21	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 17:36:54.987545+05:30	21.883865356445312	86.44683074951172	0	Prasanth	127.0.0.1
22	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 17:37:04.473647+05:30	20.939476013183594	86.49972534179688	0	Prasanth	127.0.0.1
23	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 17:37:55.056119+05:30	21.804359436035156	87.28347778320312	0	Prasanth	127.0.0.1
24	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 17:38:04.550257+05:30	21.843597412109375	87.26547241210938	0	Prasanth	127.0.0.1
25	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 17:38:55.136365+05:30	27.34217071533203	88.4310073852539	0	Prasanth	127.0.0.1
26	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 17:39:04.63756+05:30	27.449569702148438	88.12423706054688	0	Prasanth	127.0.0.1
27	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 17:39:55.214312+05:30	16.59662628173828	87.96898651123047	0	Prasanth	127.0.0.1
28	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 17:40:04.710314+05:30	16.5533447265625	88.05028533935547	0	Prasanth	127.0.0.1
29	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 17:40:55.276198+05:30	24.017074584960938	90.87139129638672	0	Prasanth	127.0.0.1
30	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 17:41:04.802146+05:30	24.057205200195312	90.70781707763672	0	Prasanth	127.0.0.1
31	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 17:41:55.347784+05:30	21.57990264892578	91.50226593017578	0	Prasanth	127.0.0.1
32	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 17:42:04.864177+05:30	22.7786865234375	92.0118637084961	0	Prasanth	127.0.0.1
33	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 17:42:55.408763+05:30	20.08112335205078	91.23571014404297	0	Prasanth	127.0.0.1
34	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 17:43:04.92832+05:30	18.96796417236328	91.18765258789062	0	Prasanth	127.0.0.1
35	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 17:43:55.473189+05:30	39.227203369140625	85.61444854736328	0	Prasanth	127.0.0.1
36	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 17:44:05.006803+05:30	39.171165466308594	86.06228637695312	0	Prasanth	127.0.0.1
37	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 17:44:55.540645+05:30	19.69884490966797	89.98175811767578	0	Prasanth	127.0.0.1
38	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 17:45:05.082737+05:30	19.568359375	90.05265808105469	0	Prasanth	127.0.0.1
39	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 17:45:55.62713+05:30	25.8348388671875	91.75454711914062	0	Prasanth	127.0.0.1
40	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 17:46:05.245116+05:30	27.407974243164062	91.88429260253906	0	Prasanth	127.0.0.1
41	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 17:46:55.733136+05:30	28.550682067871094	92.87531280517578	0	Prasanth	127.0.0.1
42	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 17:47:05.325113+05:30	28.505569458007812	92.81767272949219	0	Prasanth	127.0.0.1
43	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 17:47:55.791479+05:30	30.721656799316406	94.37322235107422	0	Prasanth	127.0.0.1
44	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 17:48:05.403921+05:30	30.292266845703125	92.35686492919922	0	Prasanth	127.0.0.1
45	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 17:48:55.862264+05:30	19.428543090820312	88.27430725097656	0	Prasanth	127.0.0.1
46	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 17:49:05.479731+05:30	18.553207397460938	88.19557189941406	0	Prasanth	127.0.0.1
47	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 17:49:55.943612+05:30	20.047653198242188	90.45098876953125	0	Prasanth	127.0.0.1
48	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 17:50:05.550624+05:30	22.80767822265625	90.99024963378906	0	Prasanth	127.0.0.1
49	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 17:50:56.039431+05:30	43.3207893371582	92.41140747070312	0	Prasanth	127.0.0.1
50	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 17:51:05.622856+05:30	42.64509201049805	92.59293365478516	0	Prasanth	127.0.0.1
51	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 17:51:56.152846+05:30	21.901084899902344	92.53694152832031	0	Prasanth	127.0.0.1
52	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 17:52:05.687382+05:30	20.07946014404297	92.61664581298828	0	Prasanth	127.0.0.1
53	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 17:52:56.258744+05:30	32.337013244628906	94.56331634521484	0	Prasanth	127.0.0.1
54	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 17:53:05.758087+05:30	31.957778930664062	94.1475601196289	0	Prasanth	127.0.0.1
55	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 17:53:56.321676+05:30	52.90797805786133	87.77385711669922	0	Prasanth	127.0.0.1
56	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 17:54:05.836647+05:30	61.59633255004883	89.2402572631836	0	Prasanth	127.0.0.1
57	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 17:54:56.400421+05:30	48.562042236328125	87.90975189208984	0	Prasanth	127.0.0.1
58	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 17:55:05.92554+05:30	39.20930099487305	87.9704360961914	0	Prasanth	127.0.0.1
59	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 17:55:56.471545+05:30	15.08917236328125	88.44939422607422	0	Prasanth	127.0.0.1
60	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 17:56:05.99178+05:30	17.297500610351562	90.50800323486328	0	Prasanth	127.0.0.1
61	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 17:56:56.560154+05:30	16.70836639404297	89.61750030517578	0	Prasanth	127.0.0.1
62	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 17:57:06.076339+05:30	14.326774597167969	89.52079772949219	0	Prasanth	127.0.0.1
63	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 17:57:56.631779+05:30	14.032279968261719	89.64483642578125	0	Prasanth	127.0.0.1
64	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 17:58:06.143382+05:30	13.913230895996094	89.68544006347656	0	Prasanth	127.0.0.1
65	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 17:58:56.718799+05:30	15.275733947753906	85.61792755126953	0	Prasanth	127.0.0.1
66	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 17:59:06.266794+05:30	15.215858459472656	85.67494201660156	0	Prasanth	127.0.0.1
67	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 17:59:56.807393+05:30	31.16498565673828	88.36383819580078	0	Prasanth	127.0.0.1
68	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 18:00:06.330325+05:30	32.08952331542969	88.42050170898438	0	Prasanth	127.0.0.1
69	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 18:00:56.870762+05:30	16.79297637939453	88.28655242919922	0	Prasanth	127.0.0.1
70	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 18:01:06.407349+05:30	15.932533264160156	88.29385375976562	0	Prasanth	127.0.0.1
71	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 18:01:56.971694+05:30	14.854721069335938	87.1260986328125	0	Prasanth	127.0.0.1
72	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 18:02:06.504843+05:30	14.851806640625	87.04522705078125	0	Prasanth	127.0.0.1
73	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 18:02:57.390869+05:30	18.882064819335938	89.41743469238281	0	Prasanth	127.0.0.1
74	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 18:03:06.587733+05:30	23.5865478515625	89.14395904541016	0	Prasanth	127.0.0.1
75	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 18:03:57.456762+05:30	27.828468322753906	84.62928009033203	0	Prasanth	127.0.0.1
76	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 18:04:06.658867+05:30	24.07330322265625	84.66035461425781	0	Prasanth	127.0.0.1
85	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 18:08:58.038669+05:30	18.206985473632812	86.8070297241211	0	Prasanth	127.0.0.1
90	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 18:11:07.294078+05:30	15.37542724609375	85.76679229736328	0	Prasanth	127.0.0.1
77	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 18:04:57.531333+05:30	17.47832489013672	86.409423828125	0	Prasanth	127.0.0.1
81	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 18:06:57.737611+05:30	14.342575073242188	86.75109100341797	0	Prasanth	127.0.0.1
88	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 18:10:07.226564+05:30	15.340225219726562	85.01373291015625	0	Prasanth	127.0.0.1
78	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 18:05:06.753163+05:30	16.602561950683594	86.42960357666016	0	Prasanth	127.0.0.1
86	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 18:09:07.161046+05:30	16.773117065429688	86.78467559814453	0	Prasanth	127.0.0.1
79	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 18:05:57.650729+05:30	14.502944946289062	90.5206298828125	0	Prasanth	127.0.0.1
82	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 18:07:06.905317+05:30	13.78936767578125	87.5916519165039	0	Prasanth	127.0.0.1
87	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 18:09:58.109421+05:30	15.192230224609375	85.01140594482422	0	Prasanth	127.0.0.1
80	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 18:06:06.836325+05:30	15.261726379394531	88.4829330444336	0	Prasanth	127.0.0.1
83	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 18:07:57.943262+05:30	15.611915588378906	88.85116577148438	0	Prasanth	127.0.0.1
84	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 18:08:07.051501+05:30	17.053794860839844	88.87976837158203	0	Prasanth	127.0.0.1
89	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-05 18:10:58.200077+05:30	15.529762268066406	85.72803497314453	0	Prasanth	127.0.0.1
118	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-06 10:00:52.260573+05:30	76.24366760253906	92.55586242675781	0	Prasanth	127.0.0.1
119	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-06 10:01:52.354672+05:30	18.06159210205078	91.81059265136719	0	Prasanth	127.0.0.1
120	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-06 10:02:52.423948+05:30	16.32525634765625	91.67150115966797	0	Prasanth	127.0.0.1
121	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-06 10:03:52.539399+05:30	16.36646270751953	91.69792175292969	0	Prasanth	127.0.0.1
122	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-06 10:04:52.656549+05:30	16.25041961669922	89.49046325683594	0	Prasanth	127.0.0.1
123	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-06 10:05:52.747036+05:30	29.498321533203125	86.98197937011719	0	Prasanth	127.0.0.1
124	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-06 10:06:52.83182+05:30	43.5523681640625	86.98749542236328	0	Prasanth	127.0.0.1
125	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-06 10:07:52.938881+05:30	32.582176208496094	84.10967254638672	0	Prasanth	127.0.0.1
126	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-06 10:08:53.033303+05:30	31.682212829589844	86.62773132324219	0	Prasanth	127.0.0.1
127	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-06 10:09:53.171788+05:30	42.02220153808594	90.25625610351562	0	Prasanth	127.0.0.1
128	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-06 10:10:53.273204+05:30	27.790252685546875	91.35911560058594	0	Prasanth	127.0.0.1
129	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-06 10:11:53.345577+05:30	27.90174102783203	90.8317642211914	0	Prasanth	127.0.0.1
130	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-06 10:12:53.420165+05:30	28.253150939941406	88.43235778808594	0	Prasanth	127.0.0.1
131	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-06 10:13:53.499335+05:30	51.06053161621094	89.59107208251953	0	Prasanth	127.0.0.1
132	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-06 10:14:53.561715+05:30	33.66437530517578	91.0117416381836	0	Prasanth	127.0.0.1
133	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-06 10:15:53.624935+05:30	58.73762512207031	94.32613372802734	0	Prasanth	127.0.0.1
134	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-06 10:16:53.827637+05:30	45.97498321533203	93.74298095703125	0	Prasanth	127.0.0.1
135	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-06 10:17:53.989273+05:30	66.53559112548828	91.6241683959961	0	Prasanth	127.0.0.1
136	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-06 10:18:54.129597+05:30	67.56409454345703	90.93745422363281	0	Prasanth	127.0.0.1
137	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-06 10:19:54.301113+05:30	49.7971305847168	92.42045593261719	0	Prasanth	127.0.0.1
138	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-06 10:20:54.62311+05:30	56.38579559326172	90.98561096191406	0	Prasanth	127.0.0.1
139	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-06 10:21:54.751606+05:30	34.74137878417969	89.72086334228516	0	Prasanth	127.0.0.1
140	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-06 10:22:54.898667+05:30	36.718788146972656	84.79053497314453	0	Prasanth	127.0.0.1
141	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-06 10:23:54.986929+05:30	33.946754455566406	87.21431732177734	0	Prasanth	127.0.0.1
142	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-06 10:34:48.149176+05:30	92.65108489990234	85.94142150878906	0	santh	127.0.0.1
143	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-06 10:35:48.215453+05:30	36.18562698364258	91.81227111816406	0	santh	127.0.0.1
144	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-06 10:36:48.37046+05:30	22.832122802734375	87.23737335205078	0	santh	127.0.0.1
145	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-06 10:37:49.344222+05:30	17.124473571777344	79.1138916015625	0	santh	127.0.0.1
146	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-06 10:38:50.311405+05:30	7.622901916503906	80.0657730102539	0	santh	127.0.0.1
147	acdec274-0041-4d9c-a441-23aa65f6f558	2026-08-06 10:41:26.62718+05:30	50.71199417114258	82.23304748535156	0	santh	127.0.0.1
148	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 12:02:39.763589+05:30	66.5550537109375	89.01004791259766	0	Prasanth	127.0.0.1
149	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 12:03:39.857863+05:30	22.517539978027344	85.45992279052734	0	Prasanth	127.0.0.1
150	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 12:04:39.99031+05:30	23.631248474121094	86.22431945800781	0	Prasanth	127.0.0.1
151	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 12:05:40.101452+05:30	22.624237060546875	86.85382843017578	0	Prasanth	127.0.0.1
152	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 12:06:40.193145+05:30	23.075729370117188	84.34859466552734	0	Prasanth	127.0.0.1
153	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 12:07:40.259281+05:30	27.0296630859375	81.52032470703125	0	Prasanth	127.0.0.1
154	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 12:08:40.35045+05:30	23.051071166992188	81.59577178955078	0	Prasanth	127.0.0.1
155	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 12:09:40.429866+05:30	39.73629379272461	86.56244659423828	0	Prasanth	127.0.0.1
156	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 12:10:40.508251+05:30	18.06969451904297	86.75888061523438	0	Prasanth	127.0.0.1
157	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 12:11:40.617611+05:30	17.66345977783203	90.64253234863281	0	Prasanth	127.0.0.1
158	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 12:12:40.723309+05:30	16.419662475585938	90.49740600585938	0	Prasanth	127.0.0.1
159	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 12:13:40.81895+05:30	16.877151489257812	89.69947814941406	0	Prasanth	127.0.0.1
160	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 12:14:40.906067+05:30	33.018836975097656	87.16780853271484	0	Prasanth	127.0.0.1
161	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 12:15:41.060606+05:30	23.054244995117188	88.73826599121094	0	Prasanth	127.0.0.1
162	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 12:16:12.423887+05:30	58.58097839355469	45.974422454833984	0	Admin	127.0.0.1
163	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 12:16:41.137713+05:30	31.687576293945312	92.32168579101562	0	Prasanth	127.0.0.1
164	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 12:17:41.226419+05:30	20.910476684570312	91.71926879882812	0	Prasanth	127.0.0.1
165	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 12:18:41.308572+05:30	19.456153869628906	88.37569427490234	0	Prasanth	127.0.0.1
166	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 12:19:41.453411+05:30	17.336753845214844	88.64999389648438	0	Prasanth	127.0.0.1
167	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 12:20:41.542654+05:30	19.23162078857422	85.04890441894531	0	Prasanth	127.0.0.1
168	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 12:21:41.640418+05:30	18.17707061767578	83.11975860595703	0	Prasanth	127.0.0.1
169	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 12:22:41.705173+05:30	16.33770751953125	83.1073226928711	0	Prasanth	127.0.0.1
170	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 12:23:41.817604+05:30	22.5146484375	84.894287109375	0	Prasanth	127.0.0.1
171	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 12:24:41.923507+05:30	19.834983825683594	82.61190795898438	0	Prasanth	127.0.0.1
172	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 12:25:42.006918+05:30	21.184371948242188	87.45242309570312	0	Prasanth	127.0.0.1
173	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 12:26:42.090499+05:30	16.397018432617188	87.70460510253906	0	Prasanth	127.0.0.1
174	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 12:27:42.214075+05:30	14.88909912109375	86.03156280517578	0	Prasanth	127.0.0.1
175	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 12:28:42.318406+05:30	16.202987670898438	88.57415771484375	0	Prasanth	127.0.0.1
176	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 12:29:42.423948+05:30	45.109619140625	86.83863067626953	0	Prasanth	127.0.0.1
177	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 12:30:42.489538+05:30	18.74500274658203	87.75111389160156	0	Prasanth	127.0.0.1
178	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 12:31:42.560561+05:30	14.261871337890625	87.13713073730469	0	Prasanth	127.0.0.1
179	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 12:32:42.651985+05:30	16.64850616455078	86.5074691772461	0	Prasanth	127.0.0.1
180	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 12:33:42.720549+05:30	15.383354187011719	82.3604965209961	0	Prasanth	127.0.0.1
181	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 12:34:42.787589+05:30	12.470161437988281	82.59400177001953	0	Prasanth	127.0.0.1
182	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 12:35:42.880636+05:30	14.098709106445312	84.4448471069336	0	Prasanth	127.0.0.1
183	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 12:36:43.20244+05:30	13.145606994628906	82.73057556152344	0	Prasanth	127.0.0.1
184	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 12:37:43.48725+05:30	13.121986389160156	82.62322998046875	0	Prasanth	127.0.0.1
185	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 12:38:43.638086+05:30	14.715126037597656	82.20606994628906	0	Prasanth	127.0.0.1
186	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 12:39:43.744161+05:30	16.828094482421875	78.44465637207031	0	Prasanth	127.0.0.1
187	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 12:40:43.825921+05:30	16.643386840820312	80.8900375366211	0	Prasanth	127.0.0.1
188	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 12:41:44.188053+05:30	13.349998474121094	81.00419616699219	0	Prasanth	127.0.0.1
189	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 12:42:44.645174+05:30	13.684700012207031	83.41288757324219	0	Prasanth	127.0.0.1
190	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 12:43:44.756199+05:30	12.404304504394531	83.49055480957031	0	Prasanth	127.0.0.1
191	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 12:44:44.834432+05:30	12.987846374511719	83.3166275024414	0	Prasanth	127.0.0.1
192	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 12:45:45.197865+05:30	14.067451477050781	84.5299301147461	0	Prasanth	127.0.0.1
193	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 12:46:45.692449+05:30	13.235519409179688	84.27029418945312	0	Prasanth	127.0.0.1
194	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 12:47:45.792602+05:30	12.676750183105469	84.2058334350586	0	Prasanth	127.0.0.1
195	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 12:48:45.840909+05:30	13.063385009765625	84.32575225830078	0	Prasanth	127.0.0.1
196	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 12:49:45.985031+05:30	17.196861267089844	80.06050109863281	0	Prasanth	127.0.0.1
197	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 12:50:46.082423+05:30	14.794509887695312	81.75222778320312	0	Prasanth	127.0.0.1
198	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 12:51:46.162195+05:30	14.19500732421875	81.48131561279297	0	Prasanth	127.0.0.1
199	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 12:52:46.238813+05:30	13.477584838867188	84.02928924560547	0	Prasanth	127.0.0.1
200	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 12:53:46.304192+05:30	14.282951354980469	84.08097076416016	0	Prasanth	127.0.0.1
201	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 12:54:46.368314+05:30	12.209869384765625	84.16837310791016	0	Prasanth	127.0.0.1
202	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 12:55:46.473739+05:30	58.057220458984375	93.88264465332031	0	Prasanth	127.0.0.1
203	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 12:56:46.783452+05:30	36.91032028198242	90.18913269042969	0	Prasanth	127.0.0.1
204	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 12:57:49.850094+05:30	52.52268600463867	86.46923828125	0	Prasanth	127.0.0.1
205	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 12:58:49.919401+05:30	58.80501937866211	87.4526138305664	0	Prasanth	127.0.0.1
206	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 12:59:50.083261+05:30	58.01410675048828	90.65744018554688	0	Prasanth	127.0.0.1
207	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 13:00:50.203795+05:30	55.67582702636719	91.28410339355469	0	Prasanth	127.0.0.1
208	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 13:01:50.293877+05:30	48.55070495605469	85.42594909667969	0	Prasanth	127.0.0.1
209	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 13:02:50.41622+05:30	33.52336120605469	86.18390655517578	0	Prasanth	127.0.0.1
210	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 13:03:50.522677+05:30	17.20030975341797	83.71331787109375	0	Prasanth	127.0.0.1
211	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 13:04:52.545778+05:30	12.93389892578125	83.679443359375	0	Prasanth	127.0.0.1
212	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 13:05:52.657267+05:30	14.489677429199219	85.4580307006836	0	Prasanth	127.0.0.1
213	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 13:06:53.115203+05:30	16.195816040039062	83.08878326416016	0	Prasanth	127.0.0.1
214	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 13:07:53.197534+05:30	14.839317321777344	79.20890808105469	0	Prasanth	127.0.0.1
215	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 13:08:53.28216+05:30	14.220123291015625	80.30634307861328	0	Prasanth	127.0.0.1
216	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 13:09:53.366811+05:30	13.379615783691406	82.9437026977539	0	Prasanth	127.0.0.1
217	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 13:10:53.441407+05:30	13.715621948242188	83.75982666015625	0	Prasanth	127.0.0.1
218	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 13:11:53.681726+05:30	13.060409545898438	82.64936828613281	0	Prasanth	127.0.0.1
219	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 13:12:53.759609+05:30	13.421707153320312	83.19400024414062	0	Prasanth	127.0.0.1
220	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 13:13:53.803014+05:30	12.442031860351562	84.00983428955078	0	Prasanth	127.0.0.1
221	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 13:14:53.869692+05:30	12.922340393066406	84.39302062988281	0	Prasanth	127.0.0.1
222	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 13:15:53.948041+05:30	13.577102661132812	85.7833480834961	0	Prasanth	127.0.0.1
223	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 13:16:54.02567+05:30	17.282333374023438	82.4969711303711	0	Prasanth	127.0.0.1
224	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 13:17:54.090658+05:30	14.741950988769531	82.71697235107422	0	Prasanth	127.0.0.1
225	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 13:18:54.168332+05:30	17.268943786621094	83.0531234741211	0	Prasanth	127.0.0.1
226	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 13:19:54.224591+05:30	14.547264099121094	85.1395034790039	0	Prasanth	127.0.0.1
227	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 13:20:54.30102+05:30	12.640419006347656	85.94915008544922	0	Prasanth	127.0.0.1
228	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 13:21:54.36393+05:30	12.626983642578125	84.83258819580078	0	Prasanth	127.0.0.1
229	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 13:22:54.426957+05:30	12.181953430175781	85.11763000488281	0	Prasanth	127.0.0.1
230	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 13:23:54.493211+05:30	14.699424743652344	85.2706527709961	0	Prasanth	127.0.0.1
231	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 13:24:54.546876+05:30	12.186515808105469	85.24844360351562	0	Prasanth	127.0.0.1
232	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 13:25:54.624317+05:30	13.010978698730469	86.12936401367188	0	Prasanth	127.0.0.1
233	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 13:26:54.705207+05:30	15.865814208984375	84.75119018554688	0	Prasanth	127.0.0.1
234	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 13:27:54.782607+05:30	14.032920837402344	81.52206420898438	0	Prasanth	127.0.0.1
235	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 13:28:54.857986+05:30	12.801002502441406	82.75733947753906	0	Prasanth	127.0.0.1
236	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 13:29:54.936376+05:30	13.323966979980469	84.91035461425781	0	Prasanth	127.0.0.1
237	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 13:30:55.234127+05:30	12.976417541503906	85.5244369506836	0	Prasanth	127.0.0.1
238	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 13:31:55.316034+05:30	12.187080383300781	85.29427337646484	0	Prasanth	127.0.0.1
239	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 13:32:55.413153+05:30	13.310752868652344	85.73543548583984	0	Prasanth	127.0.0.1
240	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 13:33:55.507422+05:30	12.622238159179688	85.64315032958984	0	Prasanth	127.0.0.1
241	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 13:34:55.59053+05:30	11.897071838378906	85.54635620117188	0	Prasanth	127.0.0.1
242	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 13:35:55.683045+05:30	13.208953857421875	86.39287567138672	0	Prasanth	127.0.0.1
243	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 13:36:55.788055+05:30	15.859992980957031	83.86914825439453	0	Prasanth	127.0.0.1
244	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 13:37:55.905191+05:30	13.283782958984375	81.92790222167969	0	Prasanth	127.0.0.1
245	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 13:38:55.998584+05:30	13.83416748046875	82.53346252441406	0	Prasanth	127.0.0.1
246	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 13:39:56.081331+05:30	13.616523742675781	85.01895904541016	0	Prasanth	127.0.0.1
247	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 13:40:56.173085+05:30	12.9105224609375	86.14673614501953	0	Prasanth	127.0.0.1
248	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 13:41:56.279284+05:30	12.431632995605469	85.94759368896484	0	Prasanth	127.0.0.1
249	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 13:42:56.362447+05:30	12.570938110351562	86.09882354736328	0	Prasanth	127.0.0.1
250	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 13:43:56.429371+05:30	12.976722717285156	86.15394592285156	0	Prasanth	127.0.0.1
251	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 13:44:56.503099+05:30	12.301017761230469	86.33402252197266	0	Prasanth	127.0.0.1
252	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 13:45:56.571701+05:30	13.326797485351562	84.41648864746094	0	Prasanth	127.0.0.1
253	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 13:54:19.471204+05:30	12.988067626953125	84.59443664550781	0	Prasanth	127.0.0.1
254	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 13:55:19.564307+05:30	13.11956787109375	85.81078338623047	0	Prasanth	127.0.0.1
255	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 13:56:19.70262+05:30	13.5321044921875	85.701171875	0	Prasanth	127.0.0.1
256	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 13:57:19.76278+05:30	16.96416473388672	82.18816375732422	0	Prasanth	127.0.0.1
257	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 13:58:19.834321+05:30	12.842926025390625	82.49107360839844	0	Prasanth	127.0.0.1
258	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 13:59:19.909355+05:30	13.195106506347656	85.19055938720703	0	Prasanth	127.0.0.1
259	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 14:00:19.980629+05:30	12.743637084960938	85.84471130371094	0	Prasanth	127.0.0.1
260	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 14:01:20.061892+05:30	12.401023864746094	85.58003997802734	0	Prasanth	127.0.0.1
261	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 14:02:20.144809+05:30	12.049545288085938	85.58206939697266	0	Prasanth	127.0.0.1
262	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 14:03:20.243662+05:30	13.178596496582031	85.43852996826172	0	Prasanth	127.0.0.1
263	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 14:04:20.314407+05:30	14.607536315917969	85.78905487060547	0	Prasanth	127.0.0.1
264	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 14:05:20.387485+05:30	13.282913208007812	86.4801254272461	0	Prasanth	127.0.0.1
265	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 14:06:20.460505+05:30	12.883354187011719	86.14669036865234	0	Prasanth	127.0.0.1
268	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 14:09:20.64293+05:30	15.146026611328125	84.5212173461914	0	Prasanth	127.0.0.1
266	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 14:07:20.513601+05:30	17.089759826660156	81.65635681152344	0	Prasanth	127.0.0.1
267	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 14:08:20.578834+05:30	12.278045654296875	81.64784240722656	0	Prasanth	127.0.0.1
270	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 14:11:20.782901+05:30	12.301078796386719	84.86631774902344	0	Prasanth	127.0.0.1
269	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 14:10:20.711199+05:30	12.884307861328125	85.13611602783203	0	Prasanth	127.0.0.1
271	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 17:43:16.611757+05:30	20.449569702148438	82.49213409423828	0	Prasanth	127.0.0.1
272	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 17:44:16.688719+05:30	17.292160034179688	81.2302017211914	0	Prasanth	127.0.0.1
273	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 17:45:16.775833+05:30	18.123138427734375	83.69182586669922	0	Prasanth	127.0.0.1
274	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 17:46:16.866136+05:30	17.9422607421875	85.2425308227539	0	Prasanth	127.0.0.1
275	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 17:47:17.037617+05:30	16.882553100585938	86.26622772216797	0	Prasanth	127.0.0.1
276	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 17:48:17.140122+05:30	32.36638641357422	84.99887084960938	0	Prasanth	127.0.0.1
277	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 17:49:17.232166+05:30	16.176788330078125	85.27549743652344	0	Prasanth	127.0.0.1
278	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 17:50:17.301916+05:30	16.61345672607422	85.74666595458984	0	Prasanth	127.0.0.1
279	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 17:51:17.379116+05:30	16.764846801757812	86.44112396240234	0	Prasanth	127.0.0.1
280	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 17:52:17.451376+05:30	26.359634399414062	81.7043685913086	0	Prasanth	127.0.0.1
281	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 17:53:17.559727+05:30	16.85407257080078	82.10579681396484	0	Prasanth	127.0.0.1
282	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 17:54:17.675788+05:30	19.378524780273438	87.42111206054688	0	Prasanth	127.0.0.1
283	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 17:55:17.787813+05:30	44.517818450927734	89.40286254882812	0	Prasanth	127.0.0.1
284	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 17:56:17.880663+05:30	34.011474609375	94.71914672851562	0	Prasanth	127.0.0.1
285	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 17:57:17.976914+05:30	38.599708557128906	93.00259399414062	0	Prasanth	127.0.0.1
286	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 17:58:18.084095+05:30	60.97865295410156	92.28495025634766	0	Prasanth	127.0.0.1
287	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 17:59:18.209759+05:30	27.74749755859375	87.70513916015625	0	Prasanth	127.0.0.1
288	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 18:00:18.292979+05:30	58.595638275146484	88.13909149169922	0	Prasanth	127.0.0.1
289	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 18:01:18.370181+05:30	44.02570343017578	88.17649841308594	0	Prasanth	127.0.0.1
290	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 18:02:18.456454+05:30	21.50110626220703	94.07438659667969	0	Prasanth	127.0.0.1
291	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 18:03:18.545608+05:30	17.0721435546875	93.994873046875	0	Prasanth	127.0.0.1
292	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 18:04:18.643249+05:30	17.35094451904297	84.16000366210938	0	Prasanth	127.0.0.1
293	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 18:05:18.736416+05:30	15.114784240722656	85.8556900024414	0	Prasanth	127.0.0.1
294	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 18:06:18.829232+05:30	14.383285522460938	86.44847869873047	0	Prasanth	127.0.0.1
295	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 18:07:18.906665+05:30	14.2392578125	86.43681335449219	0	Prasanth	127.0.0.1
296	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 18:08:18.99843+05:30	14.803703308105469	86.35033416748047	0	Prasanth	127.0.0.1
297	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 18:09:19.079116+05:30	15.02130126953125	85.65432739257812	0	Prasanth	127.0.0.1
298	dd566c5a-0c9a-427b-9095-f35b8c101834	2026-08-06 19:48:11.507718+05:30	19.079269409179688	84.16358184814453	0	Prasanth	127.0.0.1
328	f48c33d7-1444-4790-bb55-d7c3f93ce4af	2026-08-07 10:10:27.992169+05:30	79.11882019042969	60.17829895019531	0	Administrator	127.0.0.1
329	f48c33d7-1444-4790-bb55-d7c3f93ce4af	2026-08-07 10:11:28.234714+05:30	25.692047119140625	60.974639892578125	0	Administrator	127.0.0.1
330	f48c33d7-1444-4790-bb55-d7c3f93ce4af	2026-08-07 10:12:28.273416+05:30	27.81458282470703	59.8405647277832	0	Administrator	127.0.0.1
331	f48c33d7-1444-4790-bb55-d7c3f93ce4af	2026-08-07 10:13:28.364093+05:30	24.11724090576172	60.28536605834961	0	Administrator	127.0.0.1
332	f48c33d7-1444-4790-bb55-d7c3f93ce4af	2026-08-07 10:14:28.400611+05:30	27.171340942382812	60.69953536987305	0	Administrator	127.0.0.1
333	f48c33d7-1444-4790-bb55-d7c3f93ce4af	2026-08-07 10:15:28.736066+05:30	25.155723571777344	62.318084716796875	0	Administrator	127.0.0.1
334	f48c33d7-1444-4790-bb55-d7c3f93ce4af	2026-08-07 10:16:29.101284+05:30	27.24504852294922	61.86221694946289	0	Administrator	127.0.0.1
335	f48c33d7-1444-4790-bb55-d7c3f93ce4af	2026-08-07 10:17:29.146558+05:30	29.324913024902344	61.64470291137695	0	Administrator	127.0.0.1
336	f48c33d7-1444-4790-bb55-d7c3f93ce4af	2026-08-07 10:18:29.506461+05:30	19.52021026611328	61.22700119018555	0	Administrator	127.0.0.1
337	f48c33d7-1444-4790-bb55-d7c3f93ce4af	2026-08-07 10:19:29.544248+05:30	24.61237335205078	61.574764251708984	0	Administrator	127.0.0.1
338	f48c33d7-1444-4790-bb55-d7c3f93ce4af	2026-08-07 10:20:29.903212+05:30	16.952049255371094	61.60615158081055	0	Administrator	127.0.0.1
339	f48c33d7-1444-4790-bb55-d7c3f93ce4af	2026-08-07 10:21:30.264066+05:30	19.944107055664062	62.860626220703125	0	Administrator	127.0.0.1
340	f48c33d7-1444-4790-bb55-d7c3f93ce4af	2026-08-07 10:22:30.309867+05:30	31.523101806640625	62.76900100708008	0	Administrator	127.0.0.1
341	f48c33d7-1444-4790-bb55-d7c3f93ce4af	2026-08-07 10:23:30.35785+05:30	24.535079956054688	63.01826095581055	0	Administrator	127.0.0.1
342	f48c33d7-1444-4790-bb55-d7c3f93ce4af	2026-08-07 10:24:30.40676+05:30	27.7598876953125	62.076263427734375	0	Administrator	127.0.0.1
343	f48c33d7-1444-4790-bb55-d7c3f93ce4af	2026-08-07 10:25:30.453978+05:30	24.478309631347656	61.90072250366211	0	Administrator	127.0.0.1
344	f48c33d7-1444-4790-bb55-d7c3f93ce4af	2026-08-07 10:26:31.055008+05:30	31.221878051757812	64.47720336914062	0	Administrator	127.0.0.1
345	f48c33d7-1444-4790-bb55-d7c3f93ce4af	2026-08-07 10:27:31.128588+05:30	25.725814819335938	64.43850708007812	0	Administrator	127.0.0.1
346	f48c33d7-1444-4790-bb55-d7c3f93ce4af	2026-08-07 10:28:31.178503+05:30	22.85047149658203	64.53429412841797	0	Administrator	127.0.0.1
347	f48c33d7-1444-4790-bb55-d7c3f93ce4af	2026-08-07 10:29:31.230734+05:30	23.668556213378906	66.64154815673828	0	Administrator	127.0.0.1
348	f48c33d7-1444-4790-bb55-d7c3f93ce4af	2026-08-07 10:30:31.271129+05:30	19.13568115234375	63.9021110534668	0	Administrator	127.0.0.1
349	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	2026-08-18 11:54:38.280074+05:30	60.02411651611328	84.357421875	93.30643463134766	santh	192.168.1.124
350	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	2026-08-18 11:55:38.432046+05:30	6.840263366699219	84.14810180664062	93.30642700195312	santh	192.168.1.124
351	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	2026-08-18 11:56:38.50089+05:30	8.55877685546875	85.94459533691406	93.30647277832031	santh	192.168.1.124
352	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	2026-08-18 11:57:38.664947+05:30	9.92156982421875	85.04275512695312	93.30646514892578	santh	192.168.1.124
353	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	2026-08-18 11:58:38.739155+05:30	8.33734130859375	85.11279296875	93.30816650390625	santh	192.168.1.124
354	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	2026-08-18 11:59:38.882969+05:30	6.982963562011719	83.19258117675781	93.30726623535156	santh	192.168.1.124
355	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	2026-08-18 12:00:38.990346+05:30	12.181854248046875	87.30567932128906	93.30719757080078	santh	192.168.1.124
356	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	2026-08-18 12:01:39.067263+05:30	12.79449462890625	83.06730651855469	93.30731964111328	santh	192.168.1.124
357	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	2026-08-18 12:02:39.140375+05:30	11.017578125	75.31450653076172	93.30734252929688	santh	192.168.1.124
358	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	2026-08-18 12:03:39.231904+05:30	7.8963470458984375	75.88446044921875	93.3073959350586	santh	192.168.1.124
359	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	2026-08-18 12:04:39.33685+05:30	7.509178161621094	73.89244842529297	93.30741882324219	santh	192.168.1.124
360	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	2026-08-18 12:05:39.422894+05:30	7.154472351074219	74.49322509765625	93.30746459960938	santh	192.168.1.124
361	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	2026-08-18 12:06:39.498053+05:30	6.466957092285156	74.30514526367188	93.30747985839844	santh	192.168.1.124
362	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	2026-08-18 12:07:39.608686+05:30	5.0195159912109375	74.2318344116211	93.3074951171875	santh	192.168.1.124
363	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	2026-08-18 12:10:01.353968+05:30	9.664131164550781	71.18391418457031	93.30743408203125	santh	192.168.1.124
364	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	2026-08-18 12:11:01.444486+05:30	8.593269348144531	71.10690307617188	93.30745697021484	santh	192.168.1.124
365	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	2026-08-18 12:12:01.535032+05:30	8.290603637695312	71.35250854492188	93.30831909179688	santh	192.168.1.124
366	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	2026-08-18 12:13:01.699926+05:30	10.193023681640625	72.90151977539062	93.30840301513672	santh	192.168.1.124
367	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 08:55:11.651504+05:30	90.48577117919922	49.24066925048828	35.55913162231445	Administrator	192.168.1.176
368	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 08:56:11.757641+05:30	6.955574035644531	48.651336669921875	35.55900573730469	Administrator	192.168.1.176
369	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 12:24:42.361865+05:30	86.36033630371094	48.10958480834961	35.43267059326172	Administrator	192.168.1.176
370	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 12:25:42.518794+05:30	5.2243804931640625	47.95779037475586	35.432735443115234	Administrator	192.168.1.176
371	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 12:26:42.744309+05:30	2.7728805541992188	47.87787628173828	35.432823181152344	Administrator	192.168.1.176
372	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 12:27:42.841527+05:30	2.7801895141601562	47.920501708984375	35.432823181152344	Administrator	192.168.1.176
373	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 12:28:43.014788+05:30	2.3372650146484375	47.918006896972656	35.43294143676758	Administrator	192.168.1.176
374	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 12:29:43.383094+05:30	2.7270278930664062	47.9256477355957	35.43295669555664	Administrator	192.168.1.176
375	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 12:30:43.486906+05:30	4.399505615234375	47.99188995361328	35.432945251464844	Administrator	192.168.1.176
376	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 12:31:43.542786+05:30	3.0763473510742188	47.877071380615234	35.433441162109375	Administrator	192.168.1.176
377	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 12:32:43.600542+05:30	3.5017852783203125	47.79738998413086	35.4334716796875	Administrator	192.168.1.176
378	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 12:33:43.706474+05:30	28.454681396484375	57.126583099365234	35.43693542480469	Administrator	192.168.1.176
379	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 12:34:43.791764+05:30	16.24451446533203	54.3344841003418	35.43597412109375	Administrator	192.168.1.176
380	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 12:35:43.848814+05:30	13.373725891113281	54.437129974365234	35.436058044433594	Administrator	192.168.1.176
381	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 12:36:43.911842+05:30	13.053787231445312	54.61553955078125	35.43608856201172	Administrator	192.168.1.176
382	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 12:37:43.974084+05:30	12.881423950195312	54.38494873046875	35.43608856201172	Administrator	192.168.1.176
383	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 12:38:44.037279+05:30	14.842864990234375	54.07251739501953	35.43238830566406	Administrator	192.168.1.176
384	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 12:39:44.101108+05:30	13.793174743652344	51.278656005859375	35.43212890625	Administrator	192.168.1.176
385	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 12:40:44.168627+05:30	15.191627502441406	50.74512481689453	35.43212890625	Administrator	192.168.1.176
386	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 12:41:44.232365+05:30	13.534553527832031	50.759403228759766	35.432125091552734	Administrator	192.168.1.176
387	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 12:42:44.290861+05:30	13.771026611328125	49.84739685058594	35.432151794433594	Administrator	192.168.1.176
388	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 12:43:44.377568+05:30	12.419586181640625	49.66576385498047	35.43215560913086	Administrator	192.168.1.176
389	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 12:44:44.506371+05:30	12.557449340820312	50.811744689941406	35.43111038208008	Administrator	192.168.1.176
390	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 12:45:44.590699+05:30	4.369575500488281	46.44776916503906	35.431495666503906	Administrator	192.168.1.176
391	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 12:46:44.647436+05:30	4.342254638671875	46.28821563720703	35.43146514892578	Administrator	192.168.1.176
392	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 12:47:44.739566+05:30	3.012451171875	46.14755630493164	35.43195724487305	Administrator	192.168.1.176
393	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 12:48:44.823163+05:30	4.982269287109375	46.14701461791992	35.43206787109375	Administrator	192.168.1.176
394	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 12:49:46.742313+05:30	5.140968322753906	46.201698303222656	35.43206787109375	Administrator	192.168.1.176
395	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 12:50:47.381357+05:30	5.062248229980469	46.41785430908203	35.432159423828125	Administrator	192.168.1.176
396	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 12:51:47.468185+05:30	2.6503829956054688	46.304649353027344	35.432159423828125	Administrator	192.168.1.176
397	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 12:52:47.54551+05:30	4.052360534667969	45.4876823425293	35.43204879760742	Administrator	192.168.1.176
398	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 12:53:47.618902+05:30	4.865226745605469	45.256202697753906	35.43205642700195	Administrator	192.168.1.176
399	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 12:54:47.743539+05:30	3.1742630004882812	45.186546325683594	35.43257522583008	Administrator	192.168.1.176
400	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 12:55:47.825532+05:30	2.2447586059570312	45.160125732421875	35.43264389038086	Administrator	192.168.1.176
401	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 12:56:47.934884+05:30	4.611183166503906	45.42121124267578	35.43269729614258	Administrator	192.168.1.176
402	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 12:57:48.04567+05:30	2.8352127075195312	45.35792922973633	35.43269729614258	Administrator	192.168.1.176
403	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 12:58:48.393809+05:30	2.6248092651367188	45.35270309448242	35.43270492553711	Administrator	192.168.1.176
404	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 12:59:48.478019+05:30	2.872283935546875	45.39060592651367	35.432769775390625	Administrator	192.168.1.176
405	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 13:00:48.640695+05:30	4.534637451171875	45.797035217285156	35.433006286621094	Administrator	192.168.1.176
406	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 13:01:48.701029+05:30	3.5535202026367188	45.69968795776367	35.433006286621094	Administrator	192.168.1.176
407	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 13:02:48.757334+05:30	2.5373687744140625	45.65537643432617	35.43291473388672	Administrator	192.168.1.176
408	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 13:03:48.811271+05:30	2.251373291015625	45.633758544921875	35.43291473388672	Administrator	192.168.1.176
409	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 13:04:48.911165+05:30	3.8466949462890625	45.65998458862305	35.433006286621094	Administrator	192.168.1.176
410	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 13:05:49.041774+05:30	2.8622360229492188	45.655799865722656	35.433006286621094	Administrator	192.168.1.176
411	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 13:06:49.122622+05:30	2.3526992797851562	45.566673278808594	35.43304443359375	Administrator	192.168.1.176
412	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 13:07:49.264703+05:30	2.4684371948242188	45.543785095214844	35.433048248291016	Administrator	192.168.1.176
413	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 13:08:49.328473+05:30	4.77752685546875	45.73398208618164	35.433353424072266	Administrator	192.168.1.176
414	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 13:09:49.399087+05:30	2.8130340576171875	45.713050842285156	35.433353424072266	Administrator	192.168.1.176
415	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 13:10:49.46368+05:30	2.4259262084960938	45.61970138549805	35.433448791503906	Administrator	192.168.1.176
416	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 13:11:49.521175+05:30	2.2632904052734375	45.54777908325195	35.43345642089844	Administrator	192.168.1.176
417	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 13:12:49.586248+05:30	2.5124053955078125	45.570472717285156	35.43346405029297	Administrator	192.168.1.176
418	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 13:13:49.662162+05:30	5.969062805175781	45.59743118286133	35.43346405029297	Administrator	192.168.1.176
419	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 13:14:49.77582+05:30	3.5096054077148438	45.702415466308594	35.433353424072266	Administrator	192.168.1.176
420	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 13:15:49.838657+05:30	3.0050735473632812	45.832977294921875	35.433475494384766	Administrator	192.168.1.176
421	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 13:16:49.893187+05:30	3.1990890502929688	45.77276611328125	35.43349838256836	Administrator	192.168.1.176
422	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 13:17:49.95374+05:30	2.2771072387695312	45.74150848388672	35.433563232421875	Administrator	192.168.1.176
423	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 13:18:50.027699+05:30	2.2034530639648438	45.690818786621094	35.43360137939453	Administrator	192.168.1.176
424	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 13:19:50.329959+05:30	2.9521026611328125	45.71186447143555	35.43360137939453	Administrator	192.168.1.176
425	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 13:20:50.388059+05:30	3.1609039306640625	45.70464324951172	35.433616638183594	Administrator	192.168.1.176
426	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 13:21:50.459621+05:30	2.2224273681640625	45.697078704833984	35.433616638183594	Administrator	192.168.1.176
427	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 13:22:50.514759+05:30	2.5198287963867188	45.69700241088867	35.4337158203125	Administrator	192.168.1.176
428	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 13:23:50.586192+05:30	2.9102935791015625	45.66117477416992	35.4337158203125	Administrator	192.168.1.176
429	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 13:24:50.650978+05:30	3.369873046875	45.6334114074707	35.43360137939453	Administrator	192.168.1.176
432	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 13:27:50.831671+05:30	2.4314041137695312	45.65280532836914	35.433815002441406	Administrator	192.168.1.176
435	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 13:30:51.063057+05:30	2.8627700805664062	45.72941207885742	35.43407440185547	Administrator	192.168.1.176
438	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 13:33:51.310277+05:30	2.3439254760742188	45.68970489501953	35.43407440185547	Administrator	192.168.1.176
441	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 13:36:51.542845+05:30	2.483551025390625	45.64362335205078	35.434112548828125	Administrator	192.168.1.176
444	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 13:39:51.781142+05:30	3.4654541015625	45.612213134765625	35.434017181396484	Administrator	192.168.1.176
447	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 13:42:52.076363+05:30	2.9486465454101562	46.04191589355469	35.43418502807617	Administrator	192.168.1.176
450	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 13:45:52.324574+05:30	4.2519989013671875	46.72747802734375	35.434688568115234	Administrator	192.168.1.176
430	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 13:25:50.714336+05:30	2.6288223266601562	45.62185287475586	35.43384552001953	Administrator	192.168.1.176
433	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 13:28:50.891619+05:30	2.2646942138671875	45.656185150146484	35.433837890625	Administrator	192.168.1.176
436	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 13:31:51.193137+05:30	3.086944580078125	45.788047790527344	35.43407440185547	Administrator	192.168.1.176
439	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 13:34:51.369733+05:30	4.035003662109375	45.73809051513672	35.434104919433594	Administrator	192.168.1.176
442	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 13:37:51.616029+05:30	2.2746734619140625	45.61425018310547	35.434112548828125	Administrator	192.168.1.176
445	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 13:40:51.922085+05:30	12.233505249023438	46.86928939819336	35.43413162231445	Administrator	192.168.1.176
448	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 13:43:52.134423+05:30	1.57080078125	45.90029525756836	35.43418502807617	Administrator	192.168.1.176
431	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 13:26:50.775472+05:30	2.2211151123046875	45.61478805541992	35.43375015258789	Administrator	192.168.1.176
434	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 13:29:50.957429+05:30	2.7995758056640625	45.69662094116211	35.43397521972656	Administrator	192.168.1.176
437	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 13:32:51.254301+05:30	2.5186843872070312	45.73417282104492	35.43407440185547	Administrator	192.168.1.176
440	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 13:35:51.457467+05:30	2.2012939453125	45.71194076538086	35.434104919433594	Administrator	192.168.1.176
443	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 13:38:51.689829+05:30	3.1528472900390625	45.593013763427734	35.434017181396484	Administrator	192.168.1.176
446	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 13:41:51.993193+05:30	8.037635803222656	46.501686096191406	35.434120178222656	Administrator	192.168.1.176
449	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 13:44:52.25943+05:30	7.7691650390625	46.32503890991211	35.43455505371094	Administrator	192.168.1.176
451	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 13:46:52.378434+05:30	2.7282257080078125	46.20246505737305	35.434688568115234	Administrator	192.168.1.176
452	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 13:47:52.431655+05:30	3.8186492919921875	46.22942352294922	35.434688568115234	Administrator	192.168.1.176
453	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 13:48:52.499661+05:30	1.88214111328125	46.07182693481445	35.434749603271484	Administrator	192.168.1.176
454	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 13:49:52.582865+05:30	4.365867614746094	46.21064758300781	35.43475341796875	Administrator	192.168.1.176
455	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 13:50:52.686872+05:30	1.680206298828125	46.00681686401367	35.43475341796875	Administrator	192.168.1.176
456	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 13:51:52.811549+05:30	1.7904586791992188	45.95616912841797	35.43475341796875	Administrator	192.168.1.176
457	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 13:52:52.884073+05:30	1.78167724609375	45.96760940551758	35.43475341796875	Administrator	192.168.1.176
458	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 13:53:52.932686+05:30	3.7866439819335938	45.962615966796875	35.43476486206055	Administrator	192.168.1.176
459	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 13:54:52.989946+05:30	3.1954879760742188	45.82027053833008	35.43450927734375	Administrator	192.168.1.176
460	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 13:55:53.054488+05:30	43.9529914855957	50.88770294189453	35.451927185058594	Administrator	192.168.1.176
461	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 13:56:53.128046+05:30	7.947357177734375	49.65731430053711	35.443748474121094	Administrator	192.168.1.176
462	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 13:57:53.199318+05:30	3.6878662109375	49.39093017578125	35.447635650634766	Administrator	192.168.1.176
463	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 13:58:53.262437+05:30	1.972320556640625	49.16482925415039	35.44770050048828	Administrator	192.168.1.176
464	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 13:59:53.323365+05:30	2.569183349609375	48.516937255859375	35.44762420654297	Administrator	192.168.1.176
465	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 14:00:53.41187+05:30	4.299690246582031	48.66504669189453	35.447574615478516	Administrator	192.168.1.176
466	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 14:01:53.820747+05:30	2.9671478271484375	48.52238845825195	35.44757843017578	Administrator	192.168.1.176
467	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 14:02:53.916424+05:30	4.0858917236328125	48.34367370605469	35.44751739501953	Administrator	192.168.1.176
468	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 14:03:53.982238+05:30	1.6767578125	48.31429672241211	35.44758224487305	Administrator	192.168.1.176
469	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 14:04:54.045726+05:30	3.3180389404296875	48.335723876953125	35.44758224487305	Administrator	192.168.1.176
470	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 14:05:54.107801+05:30	1.9864959716796875	48.34621047973633	35.44758224487305	Administrator	192.168.1.176
471	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 14:06:54.193557+05:30	1.660064697265625	48.2644157409668	35.44759750366211	Administrator	192.168.1.176
472	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 14:07:54.293731+05:30	1.547027587890625	48.23407745361328	35.44759750366211	Administrator	192.168.1.176
473	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 14:08:54.357263+05:30	2.9779510498046875	47.61955642700195	35.447601318359375	Administrator	192.168.1.176
474	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 14:09:54.471974+05:30	1.7825088500976562	47.617061614990234	35.447601318359375	Administrator	192.168.1.176
475	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 14:10:54.55324+05:30	1.9451675415039062	47.59494400024414	35.44760513305664	Administrator	192.168.1.176
476	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 14:11:54.627082+05:30	5.17584228515625	47.915931701660156	35.447608947753906	Administrator	192.168.1.176
477	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 14:12:54.730423+05:30	3.85614013671875	47.82173538208008	35.44761276245117	Administrator	192.168.1.176
478	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 14:13:54.844639+05:30	1.89556884765625	47.754573822021484	35.44761276245117	Administrator	192.168.1.176
479	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 14:14:55.030598+05:30	5.155616760253906	47.37514114379883	35.44767379760742	Administrator	192.168.1.176
480	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 14:15:55.149492+05:30	3.7374038696289062	47.673587799072266	35.44767379760742	Administrator	192.168.1.176
481	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 14:16:55.21665+05:30	2.6783828735351562	47.48319625854492	35.44779968261719	Administrator	192.168.1.176
482	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 14:17:55.289883+05:30	1.6585540771484375	47.4343147277832	35.44779968261719	Administrator	192.168.1.176
483	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 14:18:55.360035+05:30	1.6764450073242188	47.39794921875	35.44780731201172	Administrator	192.168.1.176
484	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 14:19:55.427095+05:30	4.235252380371094	47.4008674621582	35.44780731201172	Administrator	192.168.1.176
485	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 14:20:55.50572+05:30	1.7770767211914062	47.379093170166016	35.44780731201172	Administrator	192.168.1.176
486	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 14:21:55.58532+05:30	1.722381591796875	47.36373519897461	35.44780731201172	Administrator	192.168.1.176
487	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 14:22:55.694458+05:30	1.6609115600585938	47.35544204711914	35.44780731201172	Administrator	192.168.1.176
488	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 14:23:55.799103+05:30	2.5458450317382812	47.22080993652344	35.44780731201172	Administrator	192.168.1.176
489	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 14:24:55.877699+05:30	3.1744537353515625	47.23716735839844	35.44768524169922	Administrator	192.168.1.176
490	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 14:25:55.954091+05:30	2.3884506225585938	47.30690002441406	35.44780731201172	Administrator	192.168.1.176
491	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 14:26:56.071288+05:30	1.7372512817382812	47.315773010253906	35.44780731201172	Administrator	192.168.1.176
492	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 14:27:56.181929+05:30	1.6226882934570312	47.30263900756836	35.44780731201172	Administrator	192.168.1.176
493	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 14:28:56.273729+05:30	1.4864578247070312	47.29707336425781	35.44780731201172	Administrator	192.168.1.176
494	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 14:29:56.346291+05:30	1.6089706420898438	47.28693389892578	35.44780731201172	Administrator	192.168.1.176
495	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 14:30:56.407975+05:30	2.12384033203125	47.34699249267578	35.44780731201172	Administrator	192.168.1.176
496	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 14:31:56.471302+05:30	2.2787857055664062	47.400943756103516	35.44779968261719	Administrator	192.168.1.176
497	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 14:32:56.565485+05:30	1.6435012817382812	47.32917404174805	35.44779968261719	Administrator	192.168.1.176
498	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 14:33:56.643009+05:30	1.5099868774414062	47.317806243896484	35.44779968261719	Administrator	192.168.1.176
499	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 14:34:56.756578+05:30	3.9533309936523438	47.34660720825195	35.44780731201172	Administrator	192.168.1.176
500	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 14:35:56.839174+05:30	2.5545883178710938	47.43892288208008	35.44780731201172	Administrator	192.168.1.176
501	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 14:36:57.148872+05:30	4.44622802734375	47.66828536987305	35.44780731201172	Administrator	192.168.1.176
502	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 14:37:57.244328+05:30	2.4772567749023438	47.53419494628906	35.44780731201172	Administrator	192.168.1.176
503	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 14:38:57.374437+05:30	3.2205047607421875	47.4172248840332	35.4478759765625	Administrator	192.168.1.176
504	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 14:39:57.523085+05:30	3.7865676879882812	47.420989990234375	35.4478759765625	Administrator	192.168.1.176
505	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 14:40:57.654141+05:30	2.6185150146484375	47.397064208984375	35.44424057006836	Administrator	192.168.1.176
506	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 14:41:57.726708+05:30	2.2069778442382812	47.37913131713867	35.44424057006836	Administrator	192.168.1.176
507	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 14:42:57.785838+05:30	2.2214279174804688	47.35102462768555	35.44424057006836	Administrator	192.168.1.176
508	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 14:43:57.895754+05:30	2.1235580444335938	47.337005615234375	35.44424057006836	Administrator	192.168.1.176
509	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 14:44:58.051483+05:30	3.2302703857421875	47.33501052856445	35.44426727294922	Administrator	192.168.1.176
510	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 14:45:58.400998+05:30	3.5241775512695312	47.61729431152344	35.4443473815918	Administrator	192.168.1.176
511	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 14:46:58.486702+05:30	2.9729537963867188	47.48093032836914	35.4443473815918	Administrator	192.168.1.176
512	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 14:47:58.580325+05:30	2.38916015625	47.42202377319336	35.4443473815918	Administrator	192.168.1.176
513	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 14:48:58.689253+05:30	2.360626220703125	47.38593292236328	35.4443473815918	Administrator	192.168.1.176
514	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 14:49:58.816733+05:30	3.16046142578125	47.475860595703125	35.4443473815918	Administrator	192.168.1.176
516	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 14:51:59.165965+05:30	4.7059478759765625	47.59502029418945	35.44435501098633	Administrator	192.168.1.176
521	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 14:56:59.53887+05:30	2.2643203735351562	47.39564514160156	35.44643783569336	Administrator	192.168.1.176
526	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 15:01:59.909576+05:30	5.8571319580078125	47.61199188232422	35.446563720703125	Administrator	192.168.1.176
534	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 15:10:00.737623+05:30	2.5102081298828125	47.46011734008789	35.44676208496094	Administrator	192.168.1.176
539	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 15:15:01.262238+05:30	3.9973220825195312	47.51787567138672	35.44670104980469	Administrator	192.168.1.176
515	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 14:50:59.029595+05:30	2.3525466918945312	47.4390754699707	35.44435501098633	Administrator	192.168.1.176
520	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 14:55:59.470406+05:30	2.5438232421875	47.40213394165039	35.44643783569336	Administrator	192.168.1.176
525	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 15:00:59.836625+05:30	3.246246337890625	47.54106521606445	35.44654083251953	Administrator	192.168.1.176
532	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 15:08:00.613984+05:30	2.1898880004882812	47.462615966796875	35.44663619995117	Administrator	192.168.1.176
537	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 15:13:01.076824+05:30	2.3495025634765625	47.484619140625	35.446678161621094	Administrator	192.168.1.176
517	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 14:52:59.257566+05:30	2.5603485107421875	47.49732971191406	35.44435501098633	Administrator	192.168.1.176
522	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 14:57:59.641359+05:30	2.400726318359375	47.39936828613281	35.44656753540039	Administrator	192.168.1.176
527	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 15:02:59.974251+05:30	2.5690231323242188	47.514225006103516	35.446563720703125	Administrator	192.168.1.176
533	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 15:09:00.680383+05:30	3.3008804321289062	47.425636291503906	35.44669723510742	Administrator	192.168.1.176
538	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 15:14:01.130384+05:30	2.2819976806640625	47.469486236572266	35.446678161621094	Administrator	192.168.1.176
518	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 14:53:59.336818+05:30	4.92364501953125	47.54314041137695	35.444358825683594	Administrator	192.168.1.176
523	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 14:58:59.714377+05:30	2.2479248046875	47.38739013671875	35.44657516479492	Administrator	192.168.1.176
528	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 15:04:00.050904+05:30	2.1644287109375	47.47578811645508	35.446563720703125	Administrator	192.168.1.176
530	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 15:06:00.224775+05:30	2.6171112060546875	47.51264953613281	35.446624755859375	Administrator	192.168.1.176
535	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 15:11:00.844935+05:30	2.468048095703125	47.488189697265625	35.446773529052734	Administrator	192.168.1.176
540	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 15:16:01.322137+05:30	2.9682693481445312	47.66080093383789	35.44682693481445	Administrator	192.168.1.176
519	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 14:54:59.407915+05:30	4.217689514160156	47.38681411743164	35.446372985839844	Administrator	192.168.1.176
524	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 14:59:59.771929+05:30	2.600738525390625	47.39506912231445	35.44657516479492	Administrator	192.168.1.176
529	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 15:05:00.136274+05:30	5.0560455322265625	47.45869827270508	35.446563720703125	Administrator	192.168.1.176
531	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 15:07:00.495177+05:30	2.5803298950195312	47.45762252807617	35.44663619995117	Administrator	192.168.1.176
536	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 15:12:01.017376+05:30	2.2387466430664062	47.50815963745117	35.446773529052734	Administrator	192.168.1.176
541	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 15:17:01.391627+05:30	3.0429763793945312	47.584537506103516	35.446861267089844	Administrator	192.168.1.176
542	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 15:18:01.462668+05:30	2.2797088623046875	47.49575424194336	35.446861267089844	Administrator	192.168.1.176
543	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 15:19:01.546081+05:30	2.300048828125	47.47732162475586	35.446895599365234	Administrator	192.168.1.176
544	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 15:20:01.665394+05:30	3.1243743896484375	47.54751968383789	35.446895599365234	Administrator	192.168.1.176
545	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 15:21:01.792223+05:30	3.67864990234375	47.64601516723633	35.447139739990234	Administrator	192.168.1.176
546	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 15:22:01.981965+05:30	2.40618896484375	47.54271697998047	35.447139739990234	Administrator	192.168.1.176
547	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 15:23:02.067564+05:30	2.3850326538085938	47.512996673583984	35.44715118408203	Administrator	192.168.1.176
548	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 15:24:02.183654+05:30	2.8046798706054688	47.46353530883789	35.4471549987793	Administrator	192.168.1.176
549	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 15:25:02.295865+05:30	3.979705810546875	47.46315002441406	35.447181701660156	Administrator	192.168.1.176
550	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 15:26:02.389375+05:30	2.6919097900390625	47.502052307128906	35.447242736816406	Administrator	192.168.1.176
551	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 15:27:02.65959+05:30	2.4236221313476562	47.50217056274414	35.447330474853516	Administrator	192.168.1.176
552	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 15:28:03.487753+05:30	2.3338775634765625	47.477169036865234	35.447330474853516	Administrator	192.168.1.176
553	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 15:29:03.719724+05:30	2.4638671875	47.479705810546875	35.44737243652344	Administrator	192.168.1.176
554	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 15:30:03.84798+05:30	2.6319503784179688	47.49652099609375	35.44743728637695	Administrator	192.168.1.176
555	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 15:31:03.976162+05:30	3.0198822021484375	47.51787567138672	35.44743728637695	Administrator	192.168.1.176
556	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 15:32:04.116889+05:30	2.3277435302734375	47.52962112426758	35.44743728637695	Administrator	192.168.1.176
557	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 15:33:04.230603+05:30	2.2149124145507812	47.4987907409668	35.44746780395508	Administrator	192.168.1.176
558	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 15:34:04.34251+05:30	2.9994888305664062	47.499786376953125	35.44746780395508	Administrator	192.168.1.176
559	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 15:35:04.475292+05:30	4.065315246582031	47.61494827270508	35.44747543334961	Administrator	192.168.1.176
560	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 15:36:04.588111+05:30	2.4753494262695312	47.57958221435547	35.44747543334961	Administrator	192.168.1.176
561	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 15:37:04.662647+05:30	3.02630615234375	47.68568420410156	35.44743728637695	Administrator	192.168.1.176
562	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 15:38:04.723461+05:30	2.777587890625	47.799922943115234	35.447689056396484	Administrator	192.168.1.176
563	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 15:39:04.824814+05:30	3.8552093505859375	47.68376159667969	35.44797897338867	Administrator	192.168.1.176
564	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 15:40:04.927835+05:30	8.396430969238281	47.85832977294922	35.447998046875	Administrator	192.168.1.176
565	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 16:21:36.953293+05:30	2.7013015747070312	46.220054626464844	35.44840621948242	Administrator	192.168.1.176
566	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 16:22:37.212063+05:30	1.5409393310546875	46.18791198730469	35.44840621948242	Administrator	192.168.1.176
567	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 16:23:37.291613+05:30	1.4197540283203125	46.12393569946289	35.44840621948242	Administrator	192.168.1.176
568	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 16:24:37.353059+05:30	2.2825088500976562	46.104888916015625	35.44840621948242	Administrator	192.168.1.176
569	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 16:25:37.444769+05:30	2.7407379150390625	46.10477828979492	35.44871520996094	Administrator	192.168.1.176
570	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 16:26:37.565222+05:30	1.4545211791992188	46.10466003417969	35.44871520996094	Administrator	192.168.1.176
571	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 16:27:37.65181+05:30	2.4841690063476562	46.21133804321289	35.44871520996094	Administrator	192.168.1.176
572	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 16:28:37.725512+05:30	1.4447402954101562	46.20066452026367	35.44871520996094	Administrator	192.168.1.176
573	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 16:29:37.79182+05:30	1.7506484985351562	46.16495132446289	35.44889831542969	Administrator	192.168.1.176
574	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 16:30:37.858254+05:30	8.113616943359375	46.439395904541016	35.44956970214844	Administrator	192.168.1.176
575	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 16:31:37.934105+05:30	4.180419921875	46.51001739501953	35.449859619140625	Administrator	192.168.1.176
576	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 16:32:38.030967+05:30	1.6237869262695312	46.279075622558594	35.449859619140625	Administrator	192.168.1.176
577	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 16:33:38.109507+05:30	1.327728271484375	46.24513244628906	35.449859619140625	Administrator	192.168.1.176
578	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 16:34:38.185724+05:30	2.0222930908203125	46.248008728027344	35.449867248535156	Administrator	192.168.1.176
579	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 16:35:38.259034+05:30	3.4777450561523438	46.24958419799805	35.449989318847656	Administrator	192.168.1.176
580	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 16:36:38.450041+05:30	2.6082687377929688	46.29846954345703	35.45002746582031	Administrator	192.168.1.176
581	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 16:37:38.556461+05:30	1.4173049926757812	46.25284957885742	35.45009231567383	Administrator	192.168.1.176
582	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 16:38:38.631588+05:30	3.2226943969726562	46.58816146850586	35.45034408569336	Administrator	192.168.1.176
583	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 16:39:38.696023+05:30	2.4803924560546875	46.44293212890625	35.45035934448242	Administrator	192.168.1.176
584	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 16:40:38.758568+05:30	3.1031494140625	46.36966323852539	35.45042419433594	Administrator	192.168.1.176
585	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 16:41:38.811039+05:30	1.4309539794921875	46.34450912475586	35.45042419433594	Administrator	192.168.1.176
586	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 16:42:38.945264+05:30	1.4294891357421875	46.3431282043457	35.45042419433594	Administrator	192.168.1.176
587	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 16:43:39.016491+05:30	2.2227325439453125	46.53125	35.4504280090332	Administrator	192.168.1.176
588	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 16:44:39.597722+05:30	3.7638626098632812	46.47023391723633	35.45054244995117	Administrator	192.168.1.176
589	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 16:45:39.650187+05:30	2.6335296630859375	46.47810363769531	35.45060348510742	Administrator	192.168.1.176
590	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 16:46:39.77504+05:30	3.7905426025390625	46.64157485961914	35.450599670410156	Administrator	192.168.1.176
591	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 16:47:39.89023+05:30	2.3622589111328125	46.572532653808594	35.450599670410156	Administrator	192.168.1.176
592	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 16:48:39.970486+05:30	2.194122314453125	46.52387619018555	35.450599670410156	Administrator	192.168.1.176
593	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 16:49:40.027149+05:30	3.812591552734375	46.72233200073242	35.45079040527344	Administrator	192.168.1.176
594	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 16:50:40.087312+05:30	2.5597305297851562	46.7272834777832	35.45079040527344	Administrator	192.168.1.176
595	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 16:51:40.154161+05:30	2.2079620361328125	46.44868850708008	35.45085906982422	Administrator	192.168.1.176
596	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 16:52:40.207235+05:30	4.1087493896484375	46.62786865234375	35.45158386230469	Administrator	192.168.1.176
597	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 16:53:40.26553+05:30	3.5775375366210938	46.731510162353516	35.45158767700195	Administrator	192.168.1.176
598	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 16:54:40.350336+05:30	3.3969345092773438	46.47998809814453	35.45122146606445	Administrator	192.168.1.176
599	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 16:55:40.433002+05:30	4.025245666503906	46.37077713012695	35.451271057128906	Administrator	192.168.1.176
600	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 16:56:40.500213+05:30	2.2461929321289062	46.368743896484375	35.45127868652344	Administrator	192.168.1.176
601	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 16:57:40.558845+05:30	2.1484909057617188	46.380455017089844	35.45127868652344	Administrator	192.168.1.176
602	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 16:58:40.630063+05:30	2.070343017578125	46.36259841918945	35.45127868652344	Administrator	192.168.1.176
603	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 16:59:40.70477+05:30	3.4102249145507812	46.55793762207031	35.451351165771484	Administrator	192.168.1.176
604	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 17:00:40.80033+05:30	18.890541076660156	47.185211181640625	35.45132064819336	Administrator	192.168.1.176
605	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 17:01:40.901133+05:30	19.675193786621094	47.14024353027344	35.45382308959961	Administrator	192.168.1.176
606	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 17:02:40.998164+05:30	28.204757690429688	46.550376892089844	35.453155517578125	Administrator	192.168.1.176
611	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 17:07:41.919767+05:30	2.1209030151367188	46.08807373046875	35.453407287597656	Administrator	192.168.1.176
616	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 17:12:42.378362+05:30	2.5177993774414062	45.978782653808594	35.453426361083984	Administrator	192.168.1.176
621	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 17:17:42.906544+05:30	2.2862396240234375	46.0878791809082	35.45383834838867	Administrator	192.168.1.176
626	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 17:22:43.310994+05:30	2.4119644165039062	46.26682662963867	35.45466232299805	Administrator	192.168.1.176
631	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 17:27:43.702857+05:30	2.279998779296875	46.155540466308594	35.45494079589844	Administrator	192.168.1.176
636	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 17:32:44.284547+05:30	3.1067962646484375	46.08734130859375	35.45524978637695	Administrator	192.168.1.176
607	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 17:03:41.103602+05:30	17.750930786132812	46.343204498291016	35.453338623046875	Administrator	192.168.1.176
612	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 17:08:42.013414+05:30	2.2186965942382812	46.109500885009766	35.453407287597656	Administrator	192.168.1.176
617	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 17:13:42.491262+05:30	2.1118087768554688	45.95428466796875	35.45333480834961	Administrator	192.168.1.176
622	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 17:18:42.970279+05:30	4.9849853515625	46.393585205078125	35.45462417602539	Administrator	192.168.1.176
627	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 17:23:43.400426+05:30	2.2373733520507812	46.232765197753906	35.45466613769531	Administrator	192.168.1.176
632	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 17:28:43.794718+05:30	2.7141189575195312	46.185035705566406	35.45494079589844	Administrator	192.168.1.176
637	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 17:33:44.371257+05:30	2.4153060913085938	46.09724807739258	35.45515441894531	Administrator	192.168.1.176
608	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 17:04:41.449652+05:30	5.291862487792969	46.42799377441406	35.45335006713867	Administrator	192.168.1.176
613	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 17:09:42.086452+05:30	3.5648040771484375	45.780025482177734	35.45341110229492	Administrator	192.168.1.176
618	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 17:14:42.606922+05:30	3.1439056396484375	46.14436721801758	35.45365524291992	Administrator	192.168.1.176
623	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 17:19:43.035984+05:30	2.7691802978515625	46.40825271606445	35.45462417602539	Administrator	192.168.1.176
628	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 17:24:43.490848+05:30	4.8087310791015625	46.008277893066406	35.45460510253906	Administrator	192.168.1.176
633	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 17:29:43.865228+05:30	2.1734237670898438	46.228694915771484	35.45500946044922	Administrator	192.168.1.176
638	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 17:34:44.443726+05:30	5.514457702636719	46.20174026489258	35.45515441894531	Administrator	192.168.1.176
609	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 17:05:41.522667+05:30	3.9113998413085938	46.22504806518555	35.453407287597656	Administrator	192.168.1.176
614	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 17:10:42.155897+05:30	3.658294677734375	45.8752555847168	35.45341110229492	Administrator	192.168.1.176
619	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 17:15:42.690725+05:30	4.178016662597656	46.22247314453125	35.45379638671875	Administrator	192.168.1.176
624	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 17:20:43.113678+05:30	2.3433990478515625	46.28982925415039	35.45462417602539	Administrator	192.168.1.176
629	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 17:25:43.565391+05:30	3.9624176025390625	46.10669708251953	35.45487594604492	Administrator	192.168.1.176
634	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 17:30:44.130477+05:30	9.006385803222656	46.526031494140625	35.455196380615234	Administrator	192.168.1.176
639	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 17:35:44.519658+05:30	3.695159912109375	46.145172119140625	35.45524215698242	Administrator	192.168.1.176
610	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 17:06:41.855419+05:30	2.2798309326171875	46.01338195800781	35.453407287597656	Administrator	192.168.1.176
615	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 17:11:42.268155+05:30	2.5775299072265625	46.02037048339844	35.453426361083984	Administrator	192.168.1.176
620	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 17:16:42.805438+05:30	3.0404129028320312	46.16936492919922	35.45380401611328	Administrator	192.168.1.176
625	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 17:21:43.206716+05:30	2.12945556640625	46.27308654785156	35.45466232299805	Administrator	192.168.1.176
630	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 17:26:43.630917+05:30	2.15045166015625	46.135841369628906	35.45487976074219	Administrator	192.168.1.176
635	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 17:31:44.195904+05:30	3.3879318237304688	45.96169662475586	35.45524978637695	Administrator	192.168.1.176
640	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 17:36:46.029679+05:30	2.4577102661132812	46.10773468017578	35.45524978637695	Administrator	192.168.1.176
641	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 17:37:46.093645+05:30	2.1404037475585938	46.05577850341797	35.45528793334961	Administrator	192.168.1.176
642	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 17:38:46.167608+05:30	2.5081100463867188	46.095176696777344	35.45535659790039	Administrator	192.168.1.176
643	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 17:39:46.248495+05:30	4.339935302734375	46.066375732421875	35.45535659790039	Administrator	192.168.1.176
644	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-19 17:40:46.356335+05:30	5.3534088134765625	46.17070770263672	35.45536804199219	Administrator	192.168.1.176
645	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 10:37:16.216352+05:30	79.8986587524414	72.25489044189453	59.0944938659668	Administrator	192.168.1.176
646	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 10:38:16.327529+05:30	26.248611450195312	72.31378936767578	59.103965759277344	Administrator	192.168.1.176
647	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 10:39:16.397734+05:30	44.19074249267578	72.39596557617188	59.11235046386719	Administrator	192.168.1.176
648	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 10:40:16.57136+05:30	28.804718017578125	72.48279571533203	59.113563537597656	Administrator	192.168.1.176
649	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 10:41:16.673057+05:30	33.382972717285156	72.1570053100586	59.083335876464844	Administrator	192.168.1.176
650	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 10:42:16.739708+05:30	38.15237808227539	72.01538848876953	59.08341979980469	Administrator	192.168.1.176
651	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 10:43:16.829189+05:30	43.73054504394531	71.60261535644531	59.08302688598633	Administrator	192.168.1.176
652	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 10:44:16.936555+05:30	22.707183837890625	71.66106414794922	59.082786560058594	Administrator	192.168.1.176
653	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 10:45:17.203874+05:30	34.275238037109375	72.24552154541016	59.09006118774414	Administrator	192.168.1.176
654	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 10:46:17.287623+05:30	17.793563842773438	72.27070617675781	59.08336639404297	Administrator	192.168.1.176
655	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 10:47:17.351792+05:30	13.444053649902344	71.34695434570312	59.083473205566406	Administrator	192.168.1.176
656	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 10:48:17.420454+05:30	15.720787048339844	70.04298400878906	59.077613830566406	Administrator	192.168.1.176
657	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 10:49:17.552919+05:30	17.98876190185547	70.18810272216797	59.07768630981445	Administrator	192.168.1.176
658	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 10:50:17.621023+05:30	16.103424072265625	68.76091003417969	59.07775115966797	Administrator	192.168.1.176
659	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 10:51:17.705554+05:30	27.107757568359375	69.38929748535156	59.081214904785156	Administrator	192.168.1.176
660	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 10:52:17.813473+05:30	22.250091552734375	69.47657775878906	59.09164047241211	Administrator	192.168.1.176
661	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 10:53:17.894189+05:30	20.334678649902344	68.7681655883789	59.08589172363281	Administrator	192.168.1.176
662	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 10:54:17.995267+05:30	52.91124725341797	68.88375091552734	59.09346389770508	Administrator	192.168.1.176
663	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 10:55:18.131586+05:30	28.70672607421875	69.13493347167969	59.10173034667969	Administrator	192.168.1.176
664	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 10:56:18.225838+05:30	29.624679565429688	71.0631332397461	59.10603332519531	Administrator	192.168.1.176
665	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 10:57:18.28978+05:30	30.966705322265625	70.27035522460938	59.10628890991211	Administrator	192.168.1.176
666	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 10:58:18.379971+05:30	30.80609130859375	70.31938934326172	59.108280181884766	Administrator	192.168.1.176
667	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 10:59:18.459007+05:30	38.179542541503906	72.37776947021484	59.10801696777344	Administrator	192.168.1.176
668	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 11:00:18.623221+05:30	43.04092788696289	72.69142150878906	59.11033630371094	Administrator	192.168.1.176
669	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 11:01:18.756548+05:30	31.325958251953125	70.73619079589844	59.11186218261719	Administrator	192.168.1.176
670	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 11:02:18.83506+05:30	30.349838256835938	72.69084930419922	59.11260986328125	Administrator	192.168.1.176
671	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 11:03:18.929722+05:30	38.348602294921875	70.60343933105469	59.113372802734375	Administrator	192.168.1.176
672	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 11:04:19.027314+05:30	33.30200958251953	70.45279693603516	59.11391830444336	Administrator	192.168.1.176
673	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 11:05:19.169413+05:30	21.312850952148438	70.15116119384766	59.11443328857422	Administrator	192.168.1.176
674	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 11:06:19.236697+05:30	21.973220825195312	70.14282989501953	59.08845520019531	Administrator	192.168.1.176
675	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 11:07:19.423315+05:30	50.02201461791992	73.76671600341797	59.09905242919922	Administrator	192.168.1.176
676	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 11:11:44.430716+05:30	87.85065460205078	73.33927917480469	59.066593170166016	Administrator	192.168.1.176
677	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 11:12:44.48956+05:30	44.5369987487793	72.82839965820312	59.0778694152832	Administrator	192.168.1.176
678	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 11:13:44.568949+05:30	44.97964859008789	72.06230926513672	59.08633041381836	Administrator	192.168.1.176
679	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 11:14:45.519346+05:30	26.58374786376953	72.06891632080078	59.09171676635742	Administrator	192.168.1.176
680	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 11:15:46.097062+05:30	27.1226806640625	72.35845184326172	59.092742919921875	Administrator	192.168.1.176
681	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 11:16:46.157857+05:30	25.82952880859375	72.03727722167969	59.061790466308594	Administrator	192.168.1.176
682	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 11:17:46.235937+05:30	30.960494995117188	73.52291107177734	59.06193161010742	Administrator	192.168.1.176
683	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 11:18:46.314084+05:30	22.91132354736328	71.41188049316406	59.06247329711914	Administrator	192.168.1.176
684	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 11:19:46.408972+05:30	18.39739990234375	71.26070404052734	59.06302261352539	Administrator	192.168.1.176
685	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 11:20:46.484507+05:30	43.33390808105469	72.24102783203125	59.069889068603516	Administrator	192.168.1.176
686	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 11:21:46.556755+05:30	50.026641845703125	73.79405212402344	59.063838958740234	Administrator	192.168.1.176
687	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 11:22:46.639975+05:30	40.91823196411133	74.25592803955078	59.06393051147461	Administrator	192.168.1.176
688	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 11:23:46.716944+05:30	27.75494384765625	72.44831085205078	59.064273834228516	Administrator	192.168.1.176
689	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 11:24:46.781915+05:30	16.919960021972656	72.35533905029297	59.06433868408203	Administrator	192.168.1.176
690	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 11:25:46.865619+05:30	21.564910888671875	73.05415344238281	59.06452560424805	Administrator	192.168.1.176
691	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 11:26:46.94786+05:30	38.20240783691406	72.34992980957031	59.06455612182617	Administrator	192.168.1.176
692	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 11:27:47.02075+05:30	19.269638061523438	71.63468170166016	59.058624267578125	Administrator	192.168.1.176
693	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 11:28:47.096263+05:30	20.227691650390625	70.93529510498047	59.058834075927734	Administrator	192.168.1.176
694	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 11:29:47.18928+05:30	16.95391082763672	70.8713607788086	59.05948257446289	Administrator	192.168.1.176
695	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 11:30:47.315821+05:30	15.83038330078125	71.07073974609375	59.05963134765625	Administrator	192.168.1.176
696	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 11:31:47.382019+05:30	19.819984436035156	71.42716979980469	59.059749603271484	Administrator	192.168.1.176
697	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 11:32:47.454794+05:30	14.910148620605469	71.13505554199219	59.059757232666016	Administrator	192.168.1.176
698	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 11:33:47.536212+05:30	26.634605407714844	73.11666870117188	59.775394439697266	Administrator	192.168.1.176
699	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 11:34:47.7033+05:30	29.3599853515625	71.52566528320312	59.06175231933594	Administrator	192.168.1.176
700	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 11:35:47.787159+05:30	17.587928771972656	71.22806549072266	59.06180191040039	Administrator	192.168.1.176
701	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 11:36:47.862154+05:30	17.395095825195312	70.85657501220703	59.061824798583984	Administrator	192.168.1.176
702	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 11:37:48.032506+05:30	30.317276000976562	70.56884002685547	59.06266403198242	Administrator	192.168.1.176
703	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 11:38:48.150146+05:30	38.39869689941406	69.88201141357422	59.07184982299805	Administrator	192.168.1.176
704	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 11:39:48.31751+05:30	64.43685913085938	70.10112762451172	59.088497161865234	Administrator	192.168.1.176
705	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 11:40:48.418189+05:30	30.167221069335938	70.8154067993164	59.064430236816406	Administrator	192.168.1.176
708	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 11:43:48.809813+05:30	31.70177459716797	69.47884368896484	59.070865631103516	Administrator	192.168.1.176
710	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 11:45:49.433268+05:30	45.488773345947266	72.92562866210938	59.06592559814453	Administrator	192.168.1.176
711	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 11:46:49.544807+05:30	57.22944641113281	78.46891784667969	59.07331085205078	Administrator	192.168.1.176
714	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 11:49:49.837048+05:30	21.458412170410156	76.0621337890625	59.073585510253906	Administrator	192.168.1.176
716	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 11:51:50.101427+05:30	33.404747009277344	75.6064453125	59.07419967651367	Administrator	192.168.1.176
719	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 11:54:50.540605+05:30	49.766693115234375	77.82325744628906	59.39133834838867	Administrator	192.168.1.176
720	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 11:55:50.656476+05:30	38.53827667236328	77.77360534667969	59.207725524902344	Administrator	192.168.1.176
722	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 11:57:50.884335+05:30	42.39419937133789	77.40902709960938	59.34507751464844	Administrator	192.168.1.176
730	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 12:05:51.990792+05:30	35.826019287109375	78.07562255859375	59.80965042114258	Administrator	192.168.1.176
731	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 12:06:52.110072+05:30	40.215660095214844	78.02174377441406	59.85892868041992	Administrator	192.168.1.176
732	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 12:07:52.225729+05:30	39.47494125366211	78.60028839111328	59.89759063720703	Administrator	192.168.1.176
706	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 11:41:48.596356+05:30	17.395095825195312	70.74701690673828	59.06479263305664	Administrator	192.168.1.176
712	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 11:47:49.643262+05:30	18.511642456054688	78.19463348388672	59.07342529296875	Administrator	192.168.1.176
718	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 11:53:50.403933+05:30	50.97514343261719	77.20128631591797	59.1075439453125	Administrator	192.168.1.176
725	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 12:00:51.222066+05:30	44.33475875854492	77.1185302734375	59.52703857421875	Administrator	192.168.1.176
728	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 12:03:51.754773+05:30	42.7455940246582	78.10215759277344	59.68526077270508	Administrator	192.168.1.176
707	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 11:42:48.723946+05:30	31.93524932861328	70.58523559570312	59.064918518066406	Administrator	192.168.1.176
709	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 11:44:48.89556+05:30	39.38789749145508	70.46078491210938	59.08336639404297	Administrator	192.168.1.176
717	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 11:52:50.260588+05:30	23.666244506835938	76.02972412109375	59.07490921020508	Administrator	192.168.1.176
721	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 11:56:50.784049+05:30	36.679527282714844	77.63763427734375	59.27184295654297	Administrator	192.168.1.176
724	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 11:59:51.09594+05:30	41.4254035949707	76.71766662597656	59.46922302246094	Administrator	192.168.1.176
727	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 12:02:51.639978+05:30	46.08728790283203	78.46438598632812	59.63819122314453	Administrator	192.168.1.176
729	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 12:04:51.880913+05:30	37.707393646240234	78.01782989501953	59.7518310546875	Administrator	192.168.1.176
733	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 12:08:52.36123+05:30	44.89876937866211	78.0837631225586	59.92066955566406	Administrator	192.168.1.176
735	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 12:10:52.581048+05:30	41.72563171386719	78.36566162109375	59.94017791748047	Administrator	192.168.1.176
713	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 11:48:49.742437+05:30	23.46131134033203	75.84732055664062	59.07347106933594	Administrator	192.168.1.176
715	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 11:50:49.96405+05:30	26.68621063232422	75.5336685180664	59.07416534423828	Administrator	192.168.1.176
723	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 11:58:50.991357+05:30	50.234710693359375	77.11177825927734	59.4226188659668	Administrator	192.168.1.176
726	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 12:01:51.433163+05:30	48.49479293823242	78.04640197753906	59.57637023925781	Administrator	192.168.1.176
734	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 12:09:52.448598+05:30	40.6693229675293	78.45317840576172	59.93239212036133	Administrator	192.168.1.176
736	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 12:11:52.759787+05:30	35.77057647705078	78.15841674804688	59.944732666015625	Administrator	192.168.1.176
737	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 12:14:53.118647+05:30	33.042869567871094	76.78682708740234	59.94368362426758	Administrator	192.168.1.176
738	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 12:15:53.247585+05:30	34.07426452636719	77.16384887695312	59.944515228271484	Administrator	192.168.1.176
739	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 12:16:53.344239+05:30	38.2910270690918	77.26606750488281	59.94593048095703	Administrator	192.168.1.176
740	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 12:17:53.418449+05:30	24.8427734375	77.12030029296875	59.91435623168945	Administrator	192.168.1.176
741	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 12:18:53.494868+05:30	21.27032470703125	76.1989974975586	59.914432525634766	Administrator	192.168.1.176
742	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 12:19:53.584418+05:30	24.05449676513672	73.75604248046875	59.91450500488281	Administrator	192.168.1.176
743	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 12:20:53.736195+05:30	30.05750274658203	73.85391998291016	59.91474533081055	Administrator	192.168.1.176
744	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 12:21:53.932282+05:30	29.253921508789062	76.06751251220703	59.91691207885742	Administrator	192.168.1.176
745	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 12:22:54.089531+05:30	27.24578094482422	76.11624145507812	59.91898727416992	Administrator	192.168.1.176
746	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 12:23:54.20101+05:30	24.88915252685547	75.355224609375	59.91911315917969	Administrator	192.168.1.176
747	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 12:24:54.319864+05:30	17.763641357421875	75.3800277709961	59.919189453125	Administrator	192.168.1.176
748	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 12:25:54.671184+05:30	21.589691162109375	75.39412689208984	59.91939926147461	Administrator	192.168.1.176
749	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 12:26:54.869523+05:30	17.65447235107422	75.54396057128906	59.91939926147461	Administrator	192.168.1.176
750	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 12:27:55.4322+05:30	18.697914123535156	75.54069519042969	59.91950607299805	Administrator	192.168.1.176
751	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 12:28:55.538691+05:30	39.94552993774414	76.04592895507812	59.91945266723633	Administrator	192.168.1.176
752	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 12:29:55.687932+05:30	47.447418212890625	78.16555786132812	59.9329833984375	Administrator	192.168.1.176
753	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 12:30:55.793345+05:30	19.24786376953125	78.05703735351562	59.932960510253906	Administrator	192.168.1.176
754	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 12:31:56.161415+05:30	17.406936645507812	78.00377655029297	59.93311309814453	Administrator	192.168.1.176
755	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 12:32:56.3103+05:30	15.070465087890625	77.7834701538086	59.933135986328125	Administrator	192.168.1.176
756	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 12:33:56.39621+05:30	18.071975708007812	77.22601318359375	59.93309783935547	Administrator	192.168.1.176
757	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 12:34:56.507248+05:30	21.694000244140625	76.04938507080078	59.93312454223633	Administrator	192.168.1.176
758	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 12:35:56.595856+05:30	18.774093627929688	76.01409912109375	59.93319320678711	Administrator	192.168.1.176
759	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 12:36:56.700149+05:30	19.842811584472656	76.03079986572266	59.9337158203125	Administrator	192.168.1.176
760	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 12:37:56.785478+05:30	24.493545532226562	76.1907730102539	59.93384552001953	Administrator	192.168.1.176
761	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 12:38:56.872789+05:30	22.821815490722656	75.72663116455078	59.93387222290039	Administrator	192.168.1.176
762	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 12:39:56.953653+05:30	17.75079345703125	75.59956359863281	59.93386459350586	Administrator	192.168.1.176
763	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 12:40:57.031667+05:30	21.745101928710938	75.38925170898438	59.933895111083984	Administrator	192.168.1.176
764	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 12:41:57.201741+05:30	22.984390258789062	75.54365539550781	59.934200286865234	Administrator	192.168.1.176
765	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 12:42:57.292577+05:30	21.384414672851562	75.66576385498047	59.934288024902344	Administrator	192.168.1.176
766	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 12:43:57.386263+05:30	22.559593200683594	74.80521392822266	59.9344596862793	Administrator	192.168.1.176
767	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 12:44:57.518298+05:30	41.55375671386719	76.19062805175781	59.934814453125	Administrator	192.168.1.176
768	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 12:45:57.612412+05:30	24.704147338867188	77.00367736816406	59.93477249145508	Administrator	192.168.1.176
769	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 12:46:57.700224+05:30	22.274864196777344	75.5250244140625	59.934730529785156	Administrator	192.168.1.176
770	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 12:47:57.780765+05:30	17.820556640625	75.71660614013672	59.93484115600586	Administrator	192.168.1.176
771	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 12:48:57.889482+05:30	19.125099182128906	75.08235168457031	59.93484115600586	Administrator	192.168.1.176
772	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 12:49:57.975884+05:30	21.6505126953125	75.08734130859375	59.935401916503906	Administrator	192.168.1.176
773	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 12:50:58.070381+05:30	22.653587341308594	74.30804443359375	59.93567657470703	Administrator	192.168.1.176
774	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 12:51:58.152726+05:30	15.944328308105469	74.34563446044922	59.93559265136719	Administrator	192.168.1.176
775	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 12:52:58.22586+05:30	17.276779174804688	74.37566375732422	59.935611724853516	Administrator	192.168.1.176
776	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 12:53:58.330428+05:30	17.25091552734375	73.63572692871094	59.934383392333984	Administrator	192.168.1.176
777	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 12:54:58.460512+05:30	17.44646453857422	73.68944549560547	59.93440628051758	Administrator	192.168.1.176
778	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 12:55:58.539726+05:30	15.964759826660156	73.76336669921875	59.93452072143555	Administrator	192.168.1.176
779	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 12:56:58.652245+05:30	17.791160583496094	74.00794982910156	59.934539794921875	Administrator	192.168.1.176
780	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 12:57:58.761372+05:30	18.100189208984375	74.06327819824219	59.934417724609375	Administrator	192.168.1.176
781	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 12:58:58.87817+05:30	18.992347717285156	74.07337951660156	59.934383392333984	Administrator	192.168.1.176
782	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 12:59:58.972786+05:30	18.235443115234375	74.15736389160156	59.93456268310547	Administrator	192.168.1.176
783	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 13:00:59.052884+05:30	22.28997802734375	73.87484741210938	59.930999755859375	Administrator	192.168.1.176
784	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 13:01:59.131708+05:30	20.301780700683594	73.19542694091797	59.93107986450195	Administrator	192.168.1.176
785	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 13:02:59.222369+05:30	21.23566436767578	73.6030502319336	59.93111801147461	Administrator	192.168.1.176
786	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 13:03:59.299469+05:30	17.751319885253906	73.46576690673828	59.93111038208008	Administrator	192.168.1.176
787	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 13:04:59.370252+05:30	18.0653076171875	73.48485565185547	59.931190490722656	Administrator	192.168.1.176
788	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 13:05:59.451951+05:30	19.784378051757812	72.87996673583984	59.93124771118164	Administrator	192.168.1.176
789	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 13:06:59.541391+05:30	16.87836456298828	72.98545837402344	59.93126678466797	Administrator	192.168.1.176
790	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 13:07:59.637111+05:30	16.787078857421875	73.16305541992188	59.93144989013672	Administrator	192.168.1.176
791	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 13:08:59.72263+05:30	17.867538452148438	73.1425552368164	59.93147659301758	Administrator	192.168.1.176
792	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 13:09:59.815776+05:30	22.658790588378906	72.95861053466797	59.931541442871094	Administrator	192.168.1.176
793	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 13:10:59.90709+05:30	16.98064422607422	73.11985778808594	59.931541442871094	Administrator	192.168.1.176
794	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 13:12:00.182358+05:30	15.838958740234375	73.12554168701172	59.93158721923828	Administrator	192.168.1.176
795	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 13:13:00.363599+05:30	16.410133361816406	73.1646728515625	59.931785583496094	Administrator	192.168.1.176
796	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 13:14:00.456158+05:30	15.153511047363281	73.11813354492188	59.93184280395508	Administrator	192.168.1.176
797	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 13:15:00.544968+05:30	17.99256134033203	73.19731140136719	59.93186950683594	Administrator	192.168.1.176
798	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 13:16:01.64252+05:30	17.164443969726562	73.45094299316406	59.93203353881836	Administrator	192.168.1.176
799	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 13:17:01.757772+05:30	25.002273559570312	74.3763198852539	59.93357467651367	Administrator	192.168.1.176
800	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 13:18:01.859304+05:30	17.04895782470703	74.31840515136719	59.93362808227539	Administrator	192.168.1.176
801	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 13:19:01.997603+05:30	19.858116149902344	74.15332794189453	59.933650970458984	Administrator	192.168.1.176
806	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 13:24:02.593423+05:30	14.69952392578125	74.05168151855469	59.933956146240234	Administrator	192.168.1.176
811	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 13:29:03.045389+05:30	20.848060607910156	74.1155014038086	59.927825927734375	Administrator	192.168.1.176
816	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 13:34:03.512248+05:30	17.222305297851562	73.9879379272461	59.92815399169922	Administrator	192.168.1.176
821	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 13:39:03.949441+05:30	19.962135314941406	74.00959777832031	59.93045425415039	Administrator	192.168.1.176
826	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 13:44:04.556522+05:30	15.097488403320312	73.8636703491211	59.931087493896484	Administrator	192.168.1.176
851	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 14:09:07.410481+05:30	17.14562225341797	73.72712707519531	59.930885314941406	Administrator	192.168.1.176
855	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 14:13:07.931264+05:30	24.72118377685547	76.177490234375	59.93146896362305	Administrator	192.168.1.176
802	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 13:20:02.18957+05:30	18.274208068847656	73.91574096679688	59.933746337890625	Administrator	192.168.1.176
807	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 13:25:02.697388+05:30	18.61888885498047	74.05271911621094	59.93495559692383	Administrator	192.168.1.176
812	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 13:30:03.153844+05:30	17.17449188232422	74.258544921875	59.92800521850586	Administrator	192.168.1.176
817	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 13:35:03.603544+05:30	18.432708740234375	74.41061401367188	59.928218841552734	Administrator	192.168.1.176
822	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 13:40:04.04787+05:30	16.645309448242188	74.0569839477539	59.93053436279297	Administrator	192.168.1.176
827	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 13:45:04.633288+05:30	15.913185119628906	74.0167007446289	59.93109893798828	Administrator	192.168.1.176
852	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 14:10:07.550093+05:30	18.803733825683594	74.14146423339844	59.931182861328125	Administrator	192.168.1.176
853	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 14:11:07.649289+05:30	18.814720153808594	74.02864074707031	59.931373596191406	Administrator	192.168.1.176
854	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 14:12:07.811038+05:30	30.094078063964844	75.38774871826172	59.93151092529297	Administrator	192.168.1.176
803	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 13:21:02.270521+05:30	18.761680603027344	73.51764678955078	59.933834075927734	Administrator	192.168.1.176
808	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 13:26:02.784446+05:30	15.631172180175781	74.07560729980469	59.92761993408203	Administrator	192.168.1.176
813	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 13:31:03.232696+05:30	18.119598388671875	73.94953918457031	59.928077697753906	Administrator	192.168.1.176
818	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 13:36:03.710806+05:30	19.20330810546875	73.94938659667969	59.92829895019531	Administrator	192.168.1.176
823	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 13:41:04.167832+05:30	20.130859375	74.05840301513672	59.93095779418945	Administrator	192.168.1.176
828	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 13:46:04.736874+05:30	19.277053833007812	74.105712890625	59.93132781982422	Administrator	192.168.1.176
804	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 13:22:02.348387+05:30	15.281646728515625	73.64690399169922	59.93388366699219	Administrator	192.168.1.176
809	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 13:27:02.865166+05:30	16.51946258544922	74.2421875	59.92768478393555	Administrator	192.168.1.176
814	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 13:32:03.331962+05:30	16.200477600097656	73.90176391601562	59.928192138671875	Administrator	192.168.1.176
819	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 13:37:03.788833+05:30	15.087814331054688	74.05298614501953	59.92832946777344	Administrator	192.168.1.176
824	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 13:42:04.371097+05:30	16.90912628173828	73.96121215820312	59.930885314941406	Administrator	192.168.1.176
829	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 13:47:04.81551+05:30	15.493812561035156	74.0678482055664	59.93135452270508	Administrator	192.168.1.176
810	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 13:28:02.960997+05:30	17.91307830810547	74.24859619140625	59.927825927734375	Administrator	192.168.1.176
815	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 13:33:03.414995+05:30	16.249053955078125	73.77873229980469	59.92820739746094	Administrator	192.168.1.176
820	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 13:38:03.867909+05:30	18.437110900878906	74.2333984375	59.92890548706055	Administrator	192.168.1.176
825	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 13:43:04.487198+05:30	15.798545837402344	73.90215301513672	59.930908203125	Administrator	192.168.1.176
830	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 13:48:04.911064+05:30	16.63208770751953	73.96328735351562	59.93122482299805	Administrator	192.168.1.176
850	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 14:08:07.329809+05:30	14.630905151367188	73.62059783935547	59.93086624145508	Administrator	192.168.1.176
856	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 14:49:23.426462+05:30	34.89176940917969	78.04471588134766	60.21076583862305	Administrator	192.168.1.176
857	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 14:50:23.575011+05:30	47.424530029296875	80.24870300292969	60.22089767456055	Administrator	192.168.1.176
858	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 14:51:23.681365+05:30	30.297035217285156	80.1552734375	60.191917419433594	Administrator	192.168.1.176
859	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 14:52:23.753651+05:30	31.09008026123047	79.62934112548828	60.190093994140625	Administrator	192.168.1.176
860	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 14:53:23.829791+05:30	31.160926818847656	79.48287963867188	60.193397521972656	Administrator	192.168.1.176
861	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 14:54:23.922822+05:30	23.755386352539062	78.22300720214844	60.19477081298828	Administrator	192.168.1.176
862	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 14:55:24.016018+05:30	34.529693603515625	78.37814331054688	60.20384979248047	Administrator	192.168.1.176
863	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 14:56:24.08692+05:30	49.35664367675781	79.14876556396484	60.24913787841797	Administrator	192.168.1.176
864	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 14:57:24.217172+05:30	46.49716567993164	80.83454132080078	60.25303649902344	Administrator	192.168.1.176
865	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 14:58:24.302399+05:30	57.479408264160156	81.96516418457031	60.25387191772461	Administrator	192.168.1.176
866	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 14:59:24.386902+05:30	46.77510452270508	79.5893325805664	60.254150390625	Administrator	192.168.1.176
867	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 15:00:24.483596+05:30	41.86826705932617	79.63402557373047	60.25483703613281	Administrator	192.168.1.176
868	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 15:01:24.560362+05:30	41.380706787109375	80.10159301757812	60.25587463378906	Administrator	192.168.1.176
869	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 15:02:24.66799+05:30	37.44641876220703	79.8322525024414	60.25582504272461	Administrator	192.168.1.176
870	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 15:03:24.808177+05:30	37.93156433105469	79.99537658691406	60.25617599487305	Administrator	192.168.1.176
871	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 15:04:24.918825+05:30	22.17949676513672	78.62002563476562	60.22527313232422	Administrator	192.168.1.176
872	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 15:05:25.029751+05:30	31.521270751953125	77.47665405273438	60.223724365234375	Administrator	192.168.1.176
873	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 15:06:25.238888+05:30	30.652381896972656	77.89997863769531	60.223365783691406	Administrator	192.168.1.176
874	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 15:07:25.650651+05:30	24.909103393554688	78.13483428955078	60.22344970703125	Administrator	192.168.1.176
875	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 15:08:25.777164+05:30	31.146568298339844	77.5378646850586	60.223663330078125	Administrator	192.168.1.176
876	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 15:09:25.856602+05:30	42.15388107299805	77.85942840576172	60.22816848754883	Administrator	192.168.1.176
877	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 15:10:26.018785+05:30	20.879127502441406	78.15596008300781	60.224205017089844	Administrator	192.168.1.176
878	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 15:11:26.119421+05:30	26.331680297851562	78.27945709228516	60.22456741333008	Administrator	192.168.1.176
879	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 15:12:26.296528+05:30	37.52771759033203	60.83168411254883	60.22419357299805	Administrator	192.168.1.176
880	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 15:13:26.444691+05:30	22.162193298339844	59.99121856689453	60.22447204589844	Administrator	192.168.1.176
881	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 15:14:26.547443+05:30	35.92063903808594	61.35515594482422	60.224510192871094	Administrator	192.168.1.176
882	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 15:15:26.660804+05:30	32.042633056640625	61.28611755371094	60.22263717651367	Administrator	192.168.1.176
883	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 15:16:26.760806+05:30	25.507896423339844	62.05911636352539	60.22308349609375	Administrator	192.168.1.176
884	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 15:17:26.837557+05:30	16.87714385986328	61.958927154541016	60.223209381103516	Administrator	192.168.1.176
885	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 15:18:26.974606+05:30	19.548095703125	61.982582092285156	60.22407531738281	Administrator	192.168.1.176
886	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 15:19:27.085893+05:30	21.01897430419922	61.117767333984375	60.224456787109375	Administrator	192.168.1.176
887	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 15:20:27.182544+05:30	17.042579650878906	61.154747009277344	60.22471618652344	Administrator	192.168.1.176
888	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 15:21:27.256386+05:30	16.12281036376953	61.1236457824707	60.22489547729492	Administrator	192.168.1.176
889	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 15:22:27.348248+05:30	19.069580078125	60.068363189697266	60.225276947021484	Administrator	192.168.1.176
890	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 15:23:27.420895+05:30	16.2821044921875	60.1381721496582	60.2254524230957	Administrator	192.168.1.176
891	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 15:24:27.484769+05:30	17.229408264160156	60.173194885253906	60.22564697265625	Administrator	192.168.1.176
892	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 15:25:27.609781+05:30	17.753143310546875	59.69675827026367	60.225685119628906	Administrator	192.168.1.176
893	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 15:26:27.698327+05:30	21.95885467529297	59.044837951660156	60.2257080078125	Administrator	192.168.1.176
894	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 15:27:27.821177+05:30	17.284210205078125	59.01100540161133	60.225868225097656	Administrator	192.168.1.176
895	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 15:28:27.892907+05:30	18.047943115234375	59.07713317871094	60.226322174072266	Administrator	192.168.1.176
896	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	2026-11-25 15:29:27.96477+05:30	18.43238067626953	58.65983200073242	60.22550964355469	Administrator	192.168.1.176
\.


--
-- Data for Name: idle_logs; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.idle_logs (id, device_id, user_identity, start_time, end_time, duration_seconds, reason) FROM stdin;
1	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	2026-08-05 17:52:11.325302+05:30	2026-08-05 17:59:08.322125+05:30	416	Keyboard/Mouse Inactivity
2	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	2026-08-05 17:52:10.64536+05:30	2026-08-05 17:59:08.652021+05:30	418	Keyboard/Mouse Inactivity
3	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	2026-08-05 18:07:56.322275+05:30	2026-08-05 21:56:00.216806+05:30	13683	Keyboard/Mouse Inactivity
4	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	2026-08-05 18:07:56.650646+05:30	2026-08-05 21:56:00.539215+05:30	13683	Keyboard/Mouse Inactivity
5	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	2026-08-06 12:00:17.422676+05:30	2026-08-06 12:08:46.428203+05:30	509	Keyboard/Mouse Inactivity
6	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	2026-08-06 12:09:04.416863+05:30	2026-08-06 12:14:15.421327+05:30	311	Keyboard/Mouse Inactivity
7	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	2026-08-06 12:16:54.41902+05:30	2026-08-06 12:25:34.434934+05:30	520	Keyboard/Mouse Inactivity
8	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	2026-08-06 12:29:04.421699+05:30	2026-08-06 12:54:59.43587+05:30	1555	Keyboard/Mouse Inactivity
9	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	2026-08-06 13:02:30.430745+05:30	2026-08-06 14:16:29.431788+05:30	4439	Keyboard/Mouse Inactivity
10	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	2026-08-06 14:17:01.431584+05:30	2026-08-06 14:22:15.435967+05:30	314	Keyboard/Mouse Inactivity
11	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	2026-08-06 14:26:54.428687+05:30	2026-08-06 14:32:10.429553+05:30	316	Keyboard/Mouse Inactivity
12	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	2026-08-06 14:55:16.438043+05:30	2026-08-06 15:03:26.427898+05:30	489	Keyboard/Mouse Inactivity
13	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	2026-08-06 15:34:07.430663+05:30	2026-08-06 15:41:12.44269+05:30	425	Keyboard/Mouse Inactivity
14	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	2026-08-06 16:02:06.442286+05:30	2026-08-06 16:31:00.451508+05:30	1734	Keyboard/Mouse Inactivity
15	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	2026-08-06 16:38:29.430438+05:30	2026-08-06 16:45:11.437787+05:30	402	Keyboard/Mouse Inactivity
16	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	2026-08-06 17:11:36.433679+05:30	2026-08-06 17:25:57.430082+05:30	860	Keyboard/Mouse Inactivity
17	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	2026-08-06 17:36:16.431949+05:30	2026-08-06 17:47:25.439256+05:30	669	Keyboard/Mouse Inactivity
18	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	2026-11-19 12:14:22.164975+05:30	2026-11-19 12:25:26.154255+05:30	663	Keyboard/Mouse Inactivity
19	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	2026-11-19 12:25:43.169285+05:30	2026-11-19 12:32:55.169928+05:30	432	Keyboard/Mouse Inactivity
20	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	2026-11-19 12:34:33.163894+05:30	2026-11-19 12:44:13.165894+05:30	580	Keyboard/Mouse Inactivity
21	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	2026-11-19 12:46:00.167163+05:30	2026-11-19 13:55:07.164954+05:30	4146	Keyboard/Mouse Inactivity
22	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	2026-11-19 13:55:57.161364+05:30	2026-11-20 09:26:15.166135+05:30	70218	Keyboard/Mouse Inactivity
23	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	2026-11-20 09:27:30.160921+05:30	2026-11-20 09:33:24.169633+05:30	354	Keyboard/Mouse Inactivity
24	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	2026-11-20 09:33:26.155545+05:30	2026-11-23 09:02:31.791398+05:30	257345	Keyboard/Mouse Inactivity
25	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	2026-11-25 10:37:31.755876+05:30	2026-11-25 10:42:33.753947+05:30	301	Keyboard/Mouse Inactivity
26	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	2026-11-25 10:45:07.763457+05:30	2026-11-25 10:50:48.760407+05:30	340	Keyboard/Mouse Inactivity
27	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	2026-11-25 11:13:22.149521+05:30	2026-11-25 11:20:02.155475+05:30	400	Keyboard/Mouse Inactivity
28	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	2026-11-25 11:27:31.152889+05:30	2026-11-25 11:32:49.176403+05:30	318	Keyboard/Mouse Inactivity
29	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	2026-11-25 12:14:16.421095+05:30	2026-11-25 12:20:01.459682+05:30	345	Keyboard/Mouse Inactivity
30	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	2026-11-25 12:29:56.412427+05:30	2026-11-25 12:37:04.415274+05:30	428	Keyboard/Mouse Inactivity
31	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	2026-11-25 12:46:10.42228+05:30	2026-11-25 14:11:09.413307+05:30	5098	Keyboard/Mouse Inactivity
32	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	2026-11-25 14:12:10.41451+05:30	2026-11-25 14:25:20.488471+05:30	790	Keyboard/Mouse Inactivity
33	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	2026-11-25 14:26:54.422736+05:30	2026-11-25 14:36:37.4481+05:30	583	Keyboard/Mouse Inactivity
\.


--
-- Data for Name: organizations; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.organizations (id, name, created_at, updated_at) FROM stdin;
2abb8ee0-aad5-480f-a1cc-6f05d67ca3a4	Amvion	2026-07-30 10:56:03.107495+05:30	2026-07-30 10:56:03.107495+05:30
48faac51-30a1-4b06-ae24-a934477baeb3	Acme Corporation	2026-07-30 11:04:01.626961+05:30	2026-07-30 11:04:01.626961+05:30
44ae5e4a-e0b6-44b1-8675-86519bdeb7dc	TestCorp	2026-08-06 13:29:00.477508+05:30	2026-08-06 13:29:00.477508+05:30
f7dc01af-dc0c-4b13-bb0d-6a28acef26a2	Seize_org	2026-08-12 11:53:32.981877+05:30	2026-08-12 11:53:32.981877+05:30
56040294-4997-4497-9ce6-1db7a2af1e5c	Seize Technologies	2026-08-18 12:00:58.667501+05:30	2026-08-18 12:00:58.667501+05:30
\.


--
-- Data for Name: policies; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.policies (id, organization_id, name, screenshot_interval_minutes, screenshot_quality, capture_screenshots, idle_threshold_seconds, blacklisted_websites, blacklisted_applications, created_at, updated_at, productive_applications, productive_websites, neutral_applications, neutral_websites, unproductive_applications, unproductive_websites) FROM stdin;
5eaf3943-bf53-4d2a-ae02-634537356e08	48faac51-30a1-4b06-ae24-a934477baeb3	Test	10	80	t	300	{}	{}	2026-08-05 16:04:37.291862+05:30	2026-08-05 16:04:37.291862+05:30	{}	{}	{}	{}	{}	{}
0a124ee3-fb86-4997-a6e1-64a17c0cdc69	2abb8ee0-aad5-480f-a1cc-6f05d67ca3a4	Default Enrollment Policy	10	80	t	300	{}	{}	2026-08-07 10:10:27.874301+05:30	2026-08-07 10:10:27.874301+05:30	{}	{}	{}	{}	{}	{}
67170472-1e72-43ce-a666-e803ca6b81ef	2abb8ee0-aad5-480f-a1cc-6f05d67ca3a4	Developemt_team_policy	10	80	t	300	{https://mail.hostinger.com,https://github.com}	{}	2026-11-19 12:39:58.909822+05:30	2026-11-25 14:56:55.888313+05:30	{Code.exe,msedge.exe}	{}	{emp-agent.exe}	{}	{}	{https://mail.hostinger.com,https://github.com}
\.


--
-- Data for Name: refresh_tokens; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.refresh_tokens (id, user_id, token, expires_at, created_at, is_revoked) FROM stdin;
5aaa8a25-a44a-47cd-aa9d-4b2bb20e477c	f7435b23-770c-4444-8b90-eee5ff4645bf	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODU5OTQ1MzIsInN1YiI6ImY3NDM1YjIzLTc3MGMtNDQ0NC04YjkwLWVlZTVmZjQ2NDViZiIsInR5cGUiOiJyZWZyZXNoIn0.cntfMuSIhuFgSnTPIL5lQB5XES1UH4_1IqFwAKfQVik	2026-08-06 11:05:32.620888+05:30	2026-07-30 11:05:32.446266+05:30	f
66ce83de-1b34-4e95-ba42-d56d721704d0	f7435b23-770c-4444-8b90-eee5ff4645bf	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODU5OTQ1MzgsInN1YiI6ImY3NDM1YjIzLTc3MGMtNDQ0NC04YjkwLWVlZTVmZjQ2NDViZiIsInR5cGUiOiJyZWZyZXNoIn0.k_Ju6lUFg_T69gl8EUnz0Lv4ShZ4H49kGLLx6E-e_Xo	2026-08-06 11:05:38.197019+05:30	2026-07-30 11:05:38.061037+05:30	f
0ded8af0-bf0f-4912-bb21-b845324efdc0	f7435b23-770c-4444-8b90-eee5ff4645bf	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODY1Mjg1MjAsInN1YiI6ImY3NDM1YjIzLTc3MGMtNDQ0NC04YjkwLWVlZTVmZjQ2NDViZiIsInR5cGUiOiJyZWZyZXNoIn0.iSxBbh-XFm7ELM_5QkhNAMqma-WHKTAUo9N1-YczRl8	2026-08-12 15:25:20.68597+05:30	2026-08-05 15:25:20.529278+05:30	f
25caf955-4e90-4bec-ae99-c5ed0ec27b91	f7435b23-770c-4444-8b90-eee5ff4645bf	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODY1Mjg1MjIsInN1YiI6ImY3NDM1YjIzLTc3MGMtNDQ0NC04YjkwLWVlZTVmZjQ2NDViZiIsInR5cGUiOiJyZWZyZXNoIn0.xqMMqsUlcVzeJfcCgylwsqQXkK0OsTnB2NeUKX2Ydpc	2026-08-12 15:25:22.846119+05:30	2026-08-05 15:25:22.731538+05:30	t
e8fc239a-074a-45b8-a9b5-9f7f24f0c367	f7435b23-770c-4444-8b90-eee5ff4645bf	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODY1Mjg2NzAsInN1YiI6ImY3NDM1YjIzLTc3MGMtNDQ0NC04YjkwLWVlZTVmZjQ2NDViZiIsInR5cGUiOiJyZWZyZXNoIn0.tC3J_Vhy494Nb6UarQDZ33BhkH9zDwN8xi5gCd8ksEc	2026-08-12 15:27:50.053783+05:30	2026-08-05 15:27:49.88947+05:30	f
7afc58be-eff6-4413-8014-88c064ad2888	f7435b23-770c-4444-8b90-eee5ff4645bf	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODY1Mjg2NzEsInN1YiI6ImY3NDM1YjIzLTc3MGMtNDQ0NC04YjkwLWVlZTVmZjQ2NDViZiIsInR5cGUiOiJyZWZyZXNoIn0.jz_YDs4uOrgpJGyPcvRxmmAAwvXdqxvcihzGhjNesss	2026-08-12 15:27:51.974707+05:30	2026-08-05 15:27:51.869936+05:30	t
b52906d1-7a29-490d-8eaf-9ce6fe7a337a	f7435b23-770c-4444-8b90-eee5ff4645bf	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODY1Mjg3OTAsInN1YiI6ImY3NDM1YjIzLTc3MGMtNDQ0NC04YjkwLWVlZTVmZjQ2NDViZiIsInR5cGUiOiJyZWZyZXNoIn0.ReIVePPeTauSnRfHnDqvQ5gGqTgxFi9M4t7m0C8NR-8	2026-08-12 15:29:50.663108+05:30	2026-08-05 15:29:50.489657+05:30	f
e8519f0c-29cb-494e-8f20-8056a90c3e5a	f7435b23-770c-4444-8b90-eee5ff4645bf	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODY1Mjg4NjIsInN1YiI6ImY3NDM1YjIzLTc3MGMtNDQ0NC04YjkwLWVlZTVmZjQ2NDViZiIsInR5cGUiOiJyZWZyZXNoIn0.tNlNzxkv9MCIjwPc0iCtEuFZZcqYjonqeDeAzfD57uI	2026-08-12 15:31:02.613673+05:30	2026-08-05 15:31:02.452439+05:30	t
b1c06bb3-a4ff-4cce-92fa-6a3eda69628c	f7435b23-770c-4444-8b90-eee5ff4645bf	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODY1Mjg4ODAsInN1YiI6ImY3NDM1YjIzLTc3MGMtNDQ0NC04YjkwLWVlZTVmZjQ2NDViZiIsInR5cGUiOiJyZWZyZXNoIn0.GfACDRgITWJS8g_Tj6kkoL3Hf5YSyM6GFLFwWYRw2yo	2026-08-12 15:31:20.061033+05:30	2026-08-05 15:31:19.919235+05:30	f
8f7eca7a-a380-4f2e-a4c0-173323363f60	f7435b23-770c-4444-8b90-eee5ff4645bf	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODY1Mjg5MjAsInN1YiI6ImY3NDM1YjIzLTc3MGMtNDQ0NC04YjkwLWVlZTVmZjQ2NDViZiIsInR5cGUiOiJyZWZyZXNoIn0.eAKehExjacv9QdOUDWIkNfaOYrVEsPvcwQDGoVLXVtI	2026-08-12 15:32:00.308144+05:30	2026-08-05 15:32:00.160235+05:30	t
03976ad2-6246-414e-a05e-9883ec8a191a	f7435b23-770c-4444-8b90-eee5ff4645bf	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODY1MjkzNjksInN1YiI6ImY3NDM1YjIzLTc3MGMtNDQ0NC04YjkwLWVlZTVmZjQ2NDViZiIsInR5cGUiOiJyZWZyZXNoIn0.763f4FA_Sqn9rNSa9RENlHVEZCAxs6fcTJFu79VpJLI	2026-08-12 15:39:29.334792+05:30	2026-08-05 15:39:29.223319+05:30	t
48645875-4377-40fc-a66b-e93e09ee354c	f7435b23-770c-4444-8b90-eee5ff4645bf	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODY1MzQxOTAsInN1YiI6ImY3NDM1YjIzLTc3MGMtNDQ0NC04YjkwLWVlZTVmZjQ2NDViZiIsInR5cGUiOiJyZWZyZXNoIn0.XWAQdIVScGOuxINTYh0goweLUht0lyvSZMkNHXGICnA	2026-08-12 16:59:50.158879+05:30	2026-08-05 16:59:50.145002+05:30	t
af7171dd-3130-44ad-be79-fc2f124207a1	f7435b23-770c-4444-8b90-eee5ff4645bf	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODY1MzgyODEsInN1YiI6ImY3NDM1YjIzLTc3MGMtNDQ0NC04YjkwLWVlZTVmZjQ2NDViZiIsInR5cGUiOiJyZWZyZXNoIn0.y82h0K8odpOMNAHfcPELRbYkfwj02xDTKxEwTdrPbiw	2026-08-12 18:08:01.057249+05:30	2026-08-05 18:08:01.044685+05:30	f
9d4736fc-7b61-49c9-adfd-c957eef197fb	f7435b23-770c-4444-8b90-eee5ff4645bf	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODY1OTUyOTgsInN1YiI6ImY3NDM1YjIzLTc3MGMtNDQ0NC04YjkwLWVlZTVmZjQ2NDViZiIsInR5cGUiOiJyZWZyZXNoIn0.i5Ki31pQuUaQjS1PFBZY_n2Z_QLETWgvIkNooSnHeoY	2026-08-13 09:58:18.080137+05:30	2026-08-06 09:58:17.948738+05:30	t
37146369-9d2f-493c-9d13-9fa337f4f532	f7435b23-770c-4444-8b90-eee5ff4645bf	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODY1MzgyODcsInN1YiI6ImY3NDM1YjIzLTc3MGMtNDQ0NC04YjkwLWVlZTVmZjQ2NDViZiIsInR5cGUiOiJyZWZyZXNoIn0.MKVw1-a1a0cXwl3QtWKwKd2vF4QRMQI7LvlG37cxwN0	2026-08-12 18:08:07.044382+05:30	2026-08-05 18:08:06.920625+05:30	t
44eff1c4-3ca3-48ae-b48c-2ee742137bbd	f7435b23-770c-4444-8b90-eee5ff4645bf	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODY1OTUyOTIsInN1YiI6ImY3NDM1YjIzLTc3MGMtNDQ0NC04YjkwLWVlZTVmZjQ2NDViZiIsInR5cGUiOiJyZWZyZXNoIn0.VxP-akBs98rnNUiAxteV9smM6WBEzZI72BcEpYlVizo	2026-08-13 09:58:12.460665+05:30	2026-08-06 09:58:12.427549+05:30	f
515c33fd-c90c-439a-8942-be80182116ab	f7435b23-770c-4444-8b90-eee5ff4645bf	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODY1OTkwMzYsInN1YiI6ImY3NDM1YjIzLTc3MGMtNDQ0NC04YjkwLWVlZTVmZjQ2NDViZiIsInR5cGUiOiJyZWZyZXNoIn0.U6Rv-FmhM645l8AmtRsIsr9lSmlbQyby9Dx2wEPpR6I	2026-08-13 11:00:36.373031+05:30	2026-08-06 11:00:36.34619+05:30	f
9b21f3ef-f28b-43e5-a2f8-ba6fcf1b9711	f7435b23-770c-4444-8b90-eee5ff4645bf	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODY2MDU2NzUsInN1YiI6ImY3NDM1YjIzLTc3MGMtNDQ0NC04YjkwLWVlZTVmZjQ2NDViZiIsInR5cGUiOiJyZWZyZXNoIn0.8vN_lgb2z0I7AGcXNNzyFJ2rmBraZlo4-bljZ__6hoU	2026-08-13 12:51:15.905955+05:30	2026-08-06 12:51:15.787775+05:30	t
6e809373-55aa-4f59-9923-6539d36d3a9c	f7435b23-770c-4444-8b90-eee5ff4645bf	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODY1OTkyNzIsInN1YiI6ImY3NDM1YjIzLTc3MGMtNDQ0NC04YjkwLWVlZTVmZjQ2NDViZiIsInR5cGUiOiJyZWZyZXNoIn0.5EMcswcqjuxFaF-R7tbyhRjfotVXdhesIG6HohyUPns	2026-08-13 11:04:32.85428+05:30	2026-08-06 11:04:32.091281+05:30	f
e88a1fbb-c187-4b2e-8481-9f9298389f51	f7435b23-770c-4444-8b90-eee5ff4645bf	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODY2MDIwMTUsInN1YiI6ImY3NDM1YjIzLTc3MGMtNDQ0NC04YjkwLWVlZTVmZjQ2NDViZiIsInR5cGUiOiJyZWZyZXNoIn0.VZqdfTP6DAywcA9lgHn0DfCd9jN_9G9JAtJyxiTEcUg	2026-08-13 11:50:15.89653+05:30	2026-08-06 11:50:15.782518+05:30	t
1619ad50-3acc-4b81-b8c4-3e1c6318f672	5962899f-f6bf-4c82-897d-bc409cfb4359	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODY2MDQyNjgsInN1YiI6IjU5NjI4OTlmLWY2YmYtNGM4Mi04OTdkLWJjNDA5Y2ZiNDM1OSIsInR5cGUiOiJyZWZyZXNoIn0.TyVi_bBsY-zpMPmpXXbm0nl433S_xs0MpKFUaoCeYgY	2026-08-13 12:27:48.755842+05:30	2026-08-06 12:27:48.63232+05:30	t
845eb42f-ed70-434f-99c6-2c9a367af9ff	e89a37ab-5397-4c64-ab5e-82da72c25325	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODY2MDQzNDcsInN1YiI6ImU4OWEzN2FiLTUzOTctNGM2NC1hYjVlLTgyZGE3MmMyNTMyNSIsInR5cGUiOiJyZWZyZXNoIn0.ZwiWl4JkUoexMFpDMDDFggcGOmraligyV2oX0vK-UL8	2026-08-13 12:29:07.540855+05:30	2026-08-06 12:29:07.415508+05:30	t
43c0f496-6638-47d4-b424-b6b2c4149b8e	e89a37ab-5397-4c64-ab5e-82da72c25325	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODY2MDU4MzAsInN1YiI6ImU4OWEzN2FiLTUzOTctNGM2NC1hYjVlLTgyZGE3MmMyNTMyNSIsInR5cGUiOiJyZWZyZXNoIn0.P-1PAe1t_YIEln34jjNY6vLqsv1tsKVAZPHOlTupQiY	2026-08-13 12:53:50.303449+05:30	2026-08-06 12:53:50.191394+05:30	t
152487ae-02b9-45d0-bf01-f3ce37105126	f7435b23-770c-4444-8b90-eee5ff4645bf	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODY2MDYzNDIsInN1YiI6ImY3NDM1YjIzLTc3MGMtNDQ0NC04YjkwLWVlZTVmZjQ2NDViZiIsInR5cGUiOiJyZWZyZXNoIn0.uVS_zPFCTrVQVJO0VselAnhjzjNfqzY29mLtB3RRJI8	2026-08-13 13:02:22.408005+05:30	2026-08-06 13:02:22.285771+05:30	t
ef911316-6f1b-42d5-b644-334ee614a87b	e89a37ab-5397-4c64-ab5e-82da72c25325	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODY2MDc5NzQsInN1YiI6ImU4OWEzN2FiLTUzOTctNGM2NC1hYjVlLTgyZGE3MmMyNTMyNSIsInR5cGUiOiJyZWZyZXNoIn0.KzqhE07adzixgPNaYxx8g4s8xipv2AaaS6-Ul_raPxs	2026-08-13 13:29:34.205505+05:30	2026-08-06 13:29:34.09179+05:30	t
dbf27ec1-3bbc-4ac9-ab1e-13d8bba3bbd1	f7435b23-770c-4444-8b90-eee5ff4645bf	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODY2MDc5OTEsInN1YiI6ImY3NDM1YjIzLTc3MGMtNDQ0NC04YjkwLWVlZTVmZjQ2NDViZiIsInR5cGUiOiJyZWZyZXNoIn0.GnUUKF56wZ9-m6hvlleBzaVEHVUHVbbdZdBkww7SGFY	2026-08-13 13:29:51.849222+05:30	2026-08-06 13:29:51.734874+05:30	f
221d94f9-92fc-44a9-a753-f7286b657b2b	e89a37ab-5397-4c64-ab5e-82da72c25325	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODY2MDc5OTQsInN1YiI6ImU4OWEzN2FiLTUzOTctNGM2NC1hYjVlLTgyZGE3MmMyNTMyNSIsInR5cGUiOiJyZWZyZXNoIn0.MhwNDGxAWSkPqDx4VpYJF-r1mQaKP2WKExhRzvh3gt0	2026-08-13 13:29:54.165169+05:30	2026-08-06 13:29:54.039411+05:30	t
69d6fb8a-4240-4e61-88d2-fb12b7a64033	e89a37ab-5397-4c64-ab5e-82da72c25325	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODY2MjMyMDksInN1YiI6ImU4OWEzN2FiLTUzOTctNGM2NC1hYjVlLTgyZGE3MmMyNTMyNSIsInR5cGUiOiJyZWZyZXNoIn0.JZuYJJVMhjoPWZ64BTvjge58kwuXa_yGxiCOO5ZQao8	2026-08-13 17:43:29.456046+05:30	2026-08-06 17:43:29.437625+05:30	f
25a71fc6-91b3-4fed-8972-961d547820b2	e89a37ab-5397-4c64-ab5e-82da72c25325	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODY2MjMyMTQsInN1YiI6ImU4OWEzN2FiLTUzOTctNGM2NC1hYjVlLTgyZGE3MmMyNTMyNSIsInR5cGUiOiJyZWZyZXNoIn0.iMt6ChFXPjrwF8dF8pdVky3omV-vGlaPigaEionO3_0	2026-08-13 17:43:34.001306+05:30	2026-08-06 17:43:33.870348+05:30	t
27a52671-e818-4efe-9d8f-b65a990b134c	f7435b23-770c-4444-8b90-eee5ff4645bf	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODY2MjMzNDEsInN1YiI6ImY3NDM1YjIzLTc3MGMtNDQ0NC04YjkwLWVlZTVmZjQ2NDViZiIsInR5cGUiOiJyZWZyZXNoIn0.z_O7dRpz9hxINwURxGkyJvm6c1ffHGN5Ai495-iiX2E	2026-08-13 17:45:41.355389+05:30	2026-08-06 17:45:41.198158+05:30	t
f10223c3-f8b7-405d-878f-6369e823191c	f7435b23-770c-4444-8b90-eee5ff4645bf	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODY2ODIxMzYsInN1YiI6ImY3NDM1YjIzLTc3MGMtNDQ0NC04YjkwLWVlZTVmZjQ2NDViZiIsInR5cGUiOiJyZWZyZXNoIn0.0P76RR9OddV7r6p7JKwq5mvB-lsRe9jIMAwRX1vqSkU	2026-08-14 10:05:36.125091+05:30	2026-08-07 10:05:36.10137+05:30	f
258cba72-470f-4442-a908-b3bbd05286db	e89a37ab-5397-4c64-ab5e-82da72c25325	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODY2ODIxMzksInN1YiI6ImU4OWEzN2FiLTUzOTctNGM2NC1hYjVlLTgyZGE3MmMyNTMyNSIsInR5cGUiOiJyZWZyZXNoIn0.6HZgczvEEPpHgZ368FCBD3te5m5VNzyusnTU1cMIJCs	2026-08-14 10:05:39.275237+05:30	2026-08-07 10:05:39.164764+05:30	t
de551312-9b6e-4015-bd3f-98a26df135d5	5962899f-f6bf-4c82-897d-bc409cfb4359	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODY2ODI0NzgsInN1YiI6IjU5NjI4OTlmLWY2YmYtNGM4Mi04OTdkLWJjNDA5Y2ZiNDM1OSIsInR5cGUiOiJyZWZyZXNoIn0.Q6uq85M4cPmoRtiFv8i9WYsuoI2qTkfLNLHfb-t9Erw	2026-08-14 10:11:18.272575+05:30	2026-08-07 10:11:18.155257+05:30	t
65efe0e0-7ec3-4e8a-bf1f-c58befceabeb	f7435b23-770c-4444-8b90-eee5ff4645bf	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODY2ODI1MzEsInN1YiI6ImY3NDM1YjIzLTc3MGMtNDQ0NC04YjkwLWVlZTVmZjQ2NDViZiIsInR5cGUiOiJyZWZyZXNoIn0.a4XR_DubhcWfRv_QUtzP0rrdAIVGv3He4cdKQ90f2Uw	2026-08-14 10:12:11.523431+05:30	2026-08-07 10:12:11.406458+05:30	t
a7214370-a7b2-42c9-82f7-7b1efaaa77f3	e89a37ab-5397-4c64-ab5e-82da72c25325	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODY2ODI1OTksInN1YiI6ImU4OWEzN2FiLTUzOTctNGM2NC1hYjVlLTgyZGE3MmMyNTMyNSIsInR5cGUiOiJyZWZyZXNoIn0.2FyS4se_lBB5IV0rPJ6q2kqK-SflIBUpGMZ4KEGez8o	2026-08-14 10:13:19.448618+05:30	2026-08-07 10:13:19.334534+05:30	t
7725f17a-e3b6-40ce-a703-6f9de5a06f70	a8d0e6ce-3f30-4d63-ac79-26073832e94e	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODY2ODI3MTYsInN1YiI6ImE4ZDBlNmNlLTNmMzAtNGQ2My1hYzc5LTI2MDczODMyZTk0ZSIsInR5cGUiOiJyZWZyZXNoIn0._RmUYFRfHOBeYM_WCRTtuwPkyhxtRufuZUyO0lcKkK8	2026-08-14 10:15:16.553524+05:30	2026-08-07 10:15:16.420895+05:30	t
8fed1465-0323-41d0-9bfa-76165740c1b6	e89a37ab-5397-4c64-ab5e-82da72c25325	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODY2ODI3MzgsInN1YiI6ImU4OWEzN2FiLTUzOTctNGM2NC1hYjVlLTgyZGE3MmMyNTMyNSIsInR5cGUiOiJyZWZyZXNoIn0.EKtnqdwVZbXxlpKg471zOBkDVgnnpDCmrRryQFP_Y00	2026-08-14 10:15:38.510557+05:30	2026-08-07 10:15:38.382562+05:30	t
9b6f7dbd-43ed-4ac8-bf22-be1508822c39	a8d0e6ce-3f30-4d63-ac79-26073832e94e	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODY2ODI3ODQsInN1YiI6ImE4ZDBlNmNlLTNmMzAtNGQ2My1hYzc5LTI2MDczODMyZTk0ZSIsInR5cGUiOiJyZWZyZXNoIn0.tJt49KxM2-9GV_l4wwXlBnhk_Ej9xiBUrR-ihvUzFPI	2026-08-14 10:16:24.704987+05:30	2026-08-07 10:16:24.568687+05:30	t
a4beabd4-0915-4b2f-8b63-87209f18856f	e89a37ab-5397-4c64-ab5e-82da72c25325	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODY2ODI4MDMsInN1YiI6ImU4OWEzN2FiLTUzOTctNGM2NC1hYjVlLTgyZGE3MmMyNTMyNSIsInR5cGUiOiJyZWZyZXNoIn0.3EHZtD2YnGchECeSFd7h6PQlrKmuu9sK7B0lG9vYpH4	2026-08-14 10:16:43.879855+05:30	2026-08-07 10:16:43.757839+05:30	t
544b5033-ff27-4c41-944a-ec628f32c2a4	f7435b23-770c-4444-8b90-eee5ff4645bf	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODY2ODI4MTYsInN1YiI6ImY3NDM1YjIzLTc3MGMtNDQ0NC04YjkwLWVlZTVmZjQ2NDViZiIsInR5cGUiOiJyZWZyZXNoIn0.Q3pxKZbMMhz4xv0aqcjMm5gHDgTEMZGhlkpgqoAHR9U	2026-08-14 10:16:56.980663+05:30	2026-08-07 10:16:56.858321+05:30	t
ba1940df-b21f-4371-9036-aa4087953c76	5962899f-f6bf-4c82-897d-bc409cfb4359	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODY2ODI4MjcsInN1YiI6IjU5NjI4OTlmLWY2YmYtNGM4Mi04OTdkLWJjNDA5Y2ZiNDM1OSIsInR5cGUiOiJyZWZyZXNoIn0.nVJHn4Eis9unP5Hr4D3uHxSC6OMeS5yPcCNjzkx5rTk	2026-08-14 10:17:07.955979+05:30	2026-08-07 10:17:07.822712+05:30	t
9bb3361a-21aa-4db0-8910-cd6ebea0ea8d	e89a37ab-5397-4c64-ab5e-82da72c25325	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODY2ODMxMTIsInN1YiI6ImU4OWEzN2FiLTUzOTctNGM2NC1hYjVlLTgyZGE3MmMyNTMyNSIsInR5cGUiOiJyZWZyZXNoIn0.5kLbsk6gruZX2xXVxCG85hxb3a9dcgi8yRiU3PgifxE	2026-08-14 10:21:52.820337+05:30	2026-08-07 10:21:52.692646+05:30	t
53100e82-30b2-46fa-bfc9-e45e12eb47df	5962899f-f6bf-4c82-897d-bc409cfb4359	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODY2ODM0NDQsInN1YiI6IjU5NjI4OTlmLWY2YmYtNGM4Mi04OTdkLWJjNDA5Y2ZiNDM1OSIsInR5cGUiOiJyZWZyZXNoIn0.k3f5oNh8EenejkqWKNC2VWsi6tC49I2MCfYANbRvoxM	2026-08-14 10:27:24.091279+05:30	2026-08-07 10:27:23.938861+05:30	t
4ea2b745-7fdc-43db-b10f-7a939d872ec7	e89a37ab-5397-4c64-ab5e-82da72c25325	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODY2ODQxMjEsInN1YiI6ImU4OWEzN2FiLTUzOTctNGM2NC1hYjVlLTgyZGE3MmMyNTMyNSIsInR5cGUiOiJyZWZyZXNoIn0.0sLhGhsO4psRg_aoYY4IZ3fo39hpt7ZqmBT79xa5Egg	2026-08-14 10:38:41.429465+05:30	2026-08-07 10:38:41.307677+05:30	t
fe9024a8-fafd-4a3a-bc37-1c1ca378ed29	e89a37ab-5397-4c64-ab5e-82da72c25325	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODcwMzUzOTQsInN1YiI6ImU4OWEzN2FiLTUzOTctNGM2NC1hYjVlLTgyZGE3MmMyNTMyNSIsInR5cGUiOiJyZWZyZXNoIn0._yTJ-OeudoyQHYZaiRzRuSzD170c5XGQl_rCfk5WQJA	2026-08-18 12:13:14.199412+05:30	2026-08-11 12:13:14.167141+05:30	f
ec98179c-0b46-4eb2-871d-6913d8b7d011	e89a37ab-5397-4c64-ab5e-82da72c25325	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODcwMzUzOTYsInN1YiI6ImU4OWEzN2FiLTUzOTctNGM2NC1hYjVlLTgyZGE3MmMyNTMyNSIsInR5cGUiOiJyZWZyZXNoIn0.vqJkMg2uRJLhTjbSq9pMRHIeN2pSMZ2FZ3EEUbhsSPo	2026-08-18 12:13:16.710427+05:30	2026-08-11 12:13:16.557265+05:30	t
1d5690ff-c257-4fa4-af1a-b26c06de53fd	f7435b23-770c-4444-8b90-eee5ff4645bf	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODcwMzU0NDIsInN1YiI6ImY3NDM1YjIzLTc3MGMtNDQ0NC04YjkwLWVlZTVmZjQ2NDViZiIsInR5cGUiOiJyZWZyZXNoIn0.GDIUsb7pqxDQbRBriZlso7ysxax4D9elo4dToEvEPHQ	2026-08-18 12:14:02.165399+05:30	2026-08-11 12:14:01.999116+05:30	t
875be994-7f4d-4b0a-bc57-f1164247937a	a8d0e6ce-3f30-4d63-ac79-26073832e94e	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODcwMzU0NTIsInN1YiI6ImE4ZDBlNmNlLTNmMzAtNGQ2My1hYzc5LTI2MDczODMyZTk0ZSIsInR5cGUiOiJyZWZyZXNoIn0.xDvxoM0XPfGZRiLl1F6BUoFUbTXNNd4T5ICXk0kZvQ0	2026-08-18 12:14:12.518816+05:30	2026-08-11 12:14:12.357959+05:30	t
745b3a0e-72b4-46e6-a7f7-eb8baef03581	a8d0e6ce-3f30-4d63-ac79-26073832e94e	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODcxMjA1OTIsInN1YiI6ImE4ZDBlNmNlLTNmMzAtNGQ2My1hYzc5LTI2MDczODMyZTk0ZSIsInR5cGUiOiJyZWZyZXNoIn0.Y2QxP1NMp9OhLMX0CQHRP9hk_1Euo7cIZhr9IDM4m8g	2026-08-19 11:53:12.419632+05:30	2026-08-12 11:53:12.351826+05:30	f
cadd8c81-6acc-40d0-927d-173f6344621c	67bace90-0ffc-4175-9ff9-ee52ac171afb	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODcxMjA2NzksInN1YiI6IjY3YmFjZTkwLTBmZmMtNDE3NS05ZmY5LWVlNTJhYzE3MWFmYiIsInR5cGUiOiJyZWZyZXNoIn0.1Xk4Ov8FZsDRs3Ud0MExsQg7-SUB_oz_Jmmh-y_hX20	2026-08-19 11:54:39.596506+05:30	2026-08-12 11:54:39.372063+05:30	t
e75b3cbc-97a5-4547-b413-df2cfdf882fc	f7435b23-770c-4444-8b90-eee5ff4645bf	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODcxMjA4NjEsInN1YiI6ImY3NDM1YjIzLTc3MGMtNDQ0NC04YjkwLWVlZTVmZjQ2NDViZiIsInR5cGUiOiJyZWZyZXNoIn0.8z8MbmkOikjTXx5icpVUHTtklHbf3xvEMOlhbrBjOSI	2026-08-19 11:57:41.516162+05:30	2026-08-12 11:57:41.376325+05:30	t
b76453c7-68fb-4bdd-abd7-bd90658abdc5	67bace90-0ffc-4175-9ff9-ee52ac171afb	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODcxMjA5MjQsInN1YiI6IjY3YmFjZTkwLTBmZmMtNDE3NS05ZmY5LWVlNTJhYzE3MWFmYiIsInR5cGUiOiJyZWZyZXNoIn0.dLPa5fOnzyjokSqVMCraQKl_qTXka2G8tEgu4Yx77UU	2026-08-19 11:58:44.14571+05:30	2026-08-12 11:58:44.026511+05:30	f
31079a18-ad94-4b99-a552-350a429c962f	f7435b23-770c-4444-8b90-eee5ff4645bf	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODcxMjA1OTUsInN1YiI6ImY3NDM1YjIzLTc3MGMtNDQ0NC04YjkwLWVlZTVmZjQ2NDViZiIsInR5cGUiOiJyZWZyZXNoIn0.pB9Xv7JVmV_bsPIXnZe2eWXBlvMCM-WPwCTitHKY1vU	2026-08-19 11:53:15.504066+05:30	2026-08-12 11:53:15.347049+05:30	t
ff41e6ef-104a-423e-a8bc-fd07f53a97f0	f7435b23-770c-4444-8b90-eee5ff4645bf	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODcxMjA3MTYsInN1YiI6ImY3NDM1YjIzLTc3MGMtNDQ0NC04YjkwLWVlZTVmZjQ2NDViZiIsInR5cGUiOiJyZWZyZXNoIn0.CsAquOiCLN1b7pZuqkCDZp0-GHHqZn-QGajVA_L88Mg	2026-08-19 11:55:16.981426+05:30	2026-08-12 11:55:16.794406+05:30	t
1d665226-5d42-4e08-a1a9-b428a492d31f	67bace90-0ffc-4175-9ff9-ee52ac171afb	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODcxMjA3MzksInN1YiI6IjY3YmFjZTkwLTBmZmMtNDE3NS05ZmY5LWVlNTJhYzE3MWFmYiIsInR5cGUiOiJyZWZyZXNoIn0.IOR4gnhGTnhgwhb7uaZl3yAsg_VunIH-F-vlYq9mBes	2026-08-19 11:55:39.90207+05:30	2026-08-12 11:55:39.703718+05:30	t
81dae5e9-9aac-4639-9729-3eb7ee0b9f6f	67bace90-0ffc-4175-9ff9-ee52ac171afb	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODcxMjA4NzQsInN1YiI6IjY3YmFjZTkwLTBmZmMtNDE3NS05ZmY5LWVlNTJhYzE3MWFmYiIsInR5cGUiOiJyZWZyZXNoIn0.OXBGi8bcGzVZQcdrRuBxyYbrS78MVAzOK6_J2KU-f1o	2026-08-19 11:57:54.584445+05:30	2026-08-12 11:57:54.455589+05:30	t
22ee72e3-8a6e-4f06-a1ea-2210e8008c54	f7435b23-770c-4444-8b90-eee5ff4645bf	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODcxMjA5MDEsInN1YiI6ImY3NDM1YjIzLTc3MGMtNDQ0NC04YjkwLWVlZTVmZjQ2NDViZiIsInR5cGUiOiJyZWZyZXNoIn0.4LGRs4CSWmdLNdol9dJReOn5W5RK4s08juUWu_efCtQ	2026-08-19 11:58:21.393361+05:30	2026-08-12 11:58:21.263531+05:30	t
5d12e5dc-b2cf-4e78-97f2-05f1fdc5b690	67bace90-0ffc-4175-9ff9-ee52ac171afb	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODcyMDI4ODgsInN1YiI6IjY3YmFjZTkwLTBmZmMtNDE3NS05ZmY5LWVlNTJhYzE3MWFmYiIsInR5cGUiOiJyZWZyZXNoIn0.2dfadcPxQhWb-KzzIzvtPQYQIUR_tv9VETGL5wRcaO8	2026-08-20 10:44:48.432623+05:30	2026-08-13 10:44:48.286902+05:30	t
ac7cd001-e5c8-462f-a0f7-02b710c793a3	67bace90-0ffc-4175-9ff9-ee52ac171afb	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODcyMDY4OTUsInN1YiI6IjY3YmFjZTkwLTBmZmMtNDE3NS05ZmY5LWVlNTJhYzE3MWFmYiIsInR5cGUiOiJyZWZyZXNoIn0.KNA0RXSK00950mk6mscWiN1gYLB2CuK5UvJzs_Y86bI	2026-08-20 11:51:35.366663+05:30	2026-08-13 11:51:35.249757+05:30	t
c77087d6-f723-48dd-a502-d645290630b9	67bace90-0ffc-4175-9ff9-ee52ac171afb	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODcyMDc1OTEsInN1YiI6IjY3YmFjZTkwLTBmZmMtNDE3NS05ZmY5LWVlNTJhYzE3MWFmYiIsInR5cGUiOiJyZWZyZXNoIn0.wN4cABSoZ3DNNHUmc5yxTw75aQcqaha8cZilVipEs2E	2026-08-20 12:03:11.019874+05:30	2026-08-13 12:03:10.897605+05:30	t
82430a14-dfd2-4496-b08f-897122979bc1	67bace90-0ffc-4175-9ff9-ee52ac171afb	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODcyMDkwNDUsInN1YiI6IjY3YmFjZTkwLTBmZmMtNDE3NS05ZmY5LWVlNTJhYzE3MWFmYiIsInR5cGUiOiJyZWZyZXNoIn0.i4GRrmnUhw1NxpUSdGd1oU1nwuVYfXP1MmEWmuJsd68	2026-08-20 12:27:25.341885+05:30	2026-08-13 12:27:25.228693+05:30	t
b519a1e5-16e4-4c20-867f-7912ec2df3d1	67bace90-0ffc-4175-9ff9-ee52ac171afb	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODcyMTA2NjgsInN1YiI6IjY3YmFjZTkwLTBmZmMtNDE3NS05ZmY5LWVlNTJhYzE3MWFmYiIsInR5cGUiOiJyZWZyZXNoIn0.rZXXy50SHyLqvJaEheB6iuUh8QZD6-4kPlraHIlzHgE	2026-08-20 12:54:28.389587+05:30	2026-08-13 12:54:28.248149+05:30	t
53e2c5ae-9f20-49d6-9aae-c494801f4420	67bace90-0ffc-4175-9ff9-ee52ac171afb	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODc2MzYzOTMsInN1YiI6IjY3YmFjZTkwLTBmZmMtNDE3NS05ZmY5LWVlNTJhYzE3MWFmYiIsInR5cGUiOiJyZWZyZXNoIn0.daIMpSMvZKrQ93Zw-S0S6rb9GXyEQ1YGL7oyeIQM7tw	2026-08-25 11:09:53.416444+05:30	2026-08-18 11:09:52.814105+05:30	f
7d0fabb9-5ffa-408c-84d5-88b1b4d88446	5962899f-f6bf-4c82-897d-bc409cfb4359	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODc2MzY0MzIsInN1YiI6IjU5NjI4OTlmLWY2YmYtNGM4Mi04OTdkLWJjNDA5Y2ZiNDM1OSIsInR5cGUiOiJyZWZyZXNoIn0.OLVy-63Uzc9iGlonZkuSsMdInhwcUo6h4dVS57lvyow	2026-08-25 11:10:32.631177+05:30	2026-08-18 11:10:31.528315+05:30	t
2f70a3e6-bde0-4bcd-b076-40e48f70a0ee	a8d0e6ce-3f30-4d63-ac79-26073832e94e	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODc2MzY0MTAsInN1YiI6ImE4ZDBlNmNlLTNmMzAtNGQ2My1hYzc5LTI2MDczODMyZTk0ZSIsInR5cGUiOiJyZWZyZXNoIn0.wVh256VZRl_BDzbTDDFhN75T7aDgFu6N5S0oXFtNafw	2026-08-25 11:10:10.836023+05:30	2026-08-18 11:10:09.29313+05:30	t
907e6a32-cfec-4a5c-b250-cab642bacc84	67bace90-0ffc-4175-9ff9-ee52ac171afb	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODc2MzY0NDgsInN1YiI6IjY3YmFjZTkwLTBmZmMtNDE3NS05ZmY5LWVlNTJhYzE3MWFmYiIsInR5cGUiOiJyZWZyZXNoIn0.QDrZLLa4mxBps3jSu8V0SjbkV0hcZYzqdRg7zEWecbE	2026-08-25 11:10:48.761414+05:30	2026-08-18 11:10:47.266986+05:30	t
75293504-4bf2-4c21-ab58-aeb361a5701d	f7435b23-770c-4444-8b90-eee5ff4645bf	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODc2MzgwNTksInN1YiI6ImY3NDM1YjIzLTc3MGMtNDQ0NC04YjkwLWVlZTVmZjQ2NDViZiIsInR5cGUiOiJyZWZyZXNoIn0.aXpiTs0bI4oSMrCC2a3m-a0ForGiJM6OepJdpyRY9PE	2026-08-25 11:37:39.801762+05:30	2026-08-18 11:37:38.588528+05:30	t
9bd00a50-b1b0-4dcf-b68f-07ac557c12c4	67bace90-0ffc-4175-9ff9-ee52ac171afb	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODc2Mzg0MTksInN1YiI6IjY3YmFjZTkwLTBmZmMtNDE3NS05ZmY5LWVlNTJhYzE3MWFmYiIsInR5cGUiOiJyZWZyZXNoIn0.tkrvYvXzSOH8f1jMnPZ13FpLucTEOWBSC5d9gCjyLXI	2026-08-25 11:43:39.15636+05:30	2026-08-18 11:43:38.97081+05:30	t
a9a3d0f4-e5fe-45e2-96d5-4d1fdaa7141b	f7435b23-770c-4444-8b90-eee5ff4645bf	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODc2Mzg2NTMsInN1YiI6ImY3NDM1YjIzLTc3MGMtNDQ0NC04YjkwLWVlZTVmZjQ2NDViZiIsInR5cGUiOiJyZWZyZXNoIn0.YCT_yzOMlwcfBc6Ld4MpItMOchDxM5sHLU5UiJ-MYpA	2026-08-25 11:47:33.930141+05:30	2026-08-18 11:47:33.724885+05:30	t
c95d9187-f918-44a7-b9ab-58fbd631a20b	5962899f-f6bf-4c82-897d-bc409cfb4359	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODc2Mzg2NzIsInN1YiI6IjU5NjI4OTlmLWY2YmYtNGM4Mi04OTdkLWJjNDA5Y2ZiNDM1OSIsInR5cGUiOiJyZWZyZXNoIn0.xpTUXYZDz50TWX5-ofd5RSkE6Z8JSfSHaQMh5Piv908	2026-08-25 11:47:52.516454+05:30	2026-08-18 11:47:52.335576+05:30	f
cb02cc06-09f9-4651-a196-ef59091dc3ef	5962899f-f6bf-4c82-897d-bc409cfb4359	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODc4MDE4MDcsInN1YiI6IjU5NjI4OTlmLWY2YmYtNGM4Mi04OTdkLWJjNDA5Y2ZiNDM1OSIsInR5cGUiOiJyZWZyZXNoIn0.ykZcsnjVIomODMpI4veLZyzK4AX-toHMAW-V30LL-6o	2026-08-27 09:06:47.811255+05:30	2026-08-20 09:06:47.590035+05:30	t
2db75a17-534b-484d-b272-feb2fd8b5c22	5962899f-f6bf-4c82-897d-bc409cfb4359	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODc4MDU2MDEsInN1YiI6IjU5NjI4OTlmLWY2YmYtNGM4Mi04OTdkLWJjNDA5Y2ZiNDM1OSIsInR5cGUiOiJyZWZyZXNoIn0.f30KixJBErp2vnWN9Fr0_PprCv1MPf7O8j1z-liSOGo	2026-08-27 10:10:01.479624+05:30	2026-08-20 10:10:01.442416+05:30	f
3bf2cb1b-70fb-444b-a030-fec190637754	5962899f-f6bf-4c82-897d-bc409cfb4359	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODc4MDU2MzUsInN1YiI6IjU5NjI4OTlmLWY2YmYtNGM4Mi04OTdkLWJjNDA5Y2ZiNDM1OSIsInR5cGUiOiJyZWZyZXNoIn0.7OzmBss1Ijn48eKpoBwX4uFeNbD_R3lnB-LAolQ1c88	2026-08-27 10:10:35.583722+05:30	2026-08-20 10:10:35.053126+05:30	t
56074271-7cbb-4236-8415-7b36baefb206	f7435b23-770c-4444-8b90-eee5ff4645bf	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODc4MDc5NTksInN1YiI6ImY3NDM1YjIzLTc3MGMtNDQ0NC04YjkwLWVlZTVmZjQ2NDViZiIsInR5cGUiOiJyZWZyZXNoIn0.-rWX6K4Km0Xn0ZWZqdd9cy4ffeSBVUQHgQeTdfD53J8	2026-08-27 10:49:19.000412+05:30	2026-08-20 10:49:18.879285+05:30	f
266da202-e874-4404-96ab-fa2ab370fdce	5962899f-f6bf-4c82-897d-bc409cfb4359	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODgxNTI1MTYsInN1YiI6IjU5NjI4OTlmLWY2YmYtNGM4Mi04OTdkLWJjNDA5Y2ZiNDM1OSIsInR5cGUiOiJyZWZyZXNoIn0.wLU33CRkJDa53Lz7UOZT1eEinUhKgA-SulkQch5z3gU	2026-08-31 10:31:56.714156+05:30	2026-08-24 10:31:56.518245+05:30	t
6c349701-4910-4c54-9bc8-1b0aae257eea	5962899f-f6bf-4c82-897d-bc409cfb4359	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODgxNTMyODAsInN1YiI6IjU5NjI4OTlmLWY2YmYtNGM4Mi04OTdkLWJjNDA5Y2ZiNDM1OSIsInR5cGUiOiJyZWZyZXNoIn0.sApjURY-gcpuN8AZ05uQYqe-o6eQgXDwNRCiwvvv-wg	2026-08-31 10:44:40.75154+05:30	2026-08-24 10:44:40.57923+05:30	f
6c02b27a-b3fc-4318-b6fd-a60e2ab507d8	5962899f-f6bf-4c82-897d-bc409cfb4359	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODg0OTY2MjksInN1YiI6IjU5NjI4OTlmLWY2YmYtNGM4Mi04OTdkLWJjNDA5Y2ZiNDM1OSIsInR5cGUiOiJyZWZyZXNoIn0.mgx3NqbYTxq7UZ2XI0hcdeKMRsbyidMapKdwIW40vR8	2026-09-04 10:07:09.736647+05:30	2026-08-28 10:07:09.418727+05:30	t
bb9a8abd-a2dc-4932-92dc-1cd2ab352329	5962899f-f6bf-4c82-897d-bc409cfb4359	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3ODg0OTY4MzYsInN1YiI6IjU5NjI4OTlmLWY2YmYtNGM4Mi04OTdkLWJjNDA5Y2ZiNDM1OSIsInR5cGUiOiJyZWZyZXNoIn0.N5tfqzrx7ckLeT_IkS5PYziTQbYoYGkCgQhjpcmon0k	2026-09-04 10:10:36.176194+05:30	2026-08-28 10:10:35.919414+05:30	f
cafbec1e-1fd6-4ee1-a29d-d8aa7bb60412	a8d0e6ce-3f30-4d63-ac79-26073832e94e	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3OTU1MDMwNjUsInN1YiI6ImE4ZDBlNmNlLTNmMzAtNGQ2My1hYzc5LTI2MDczODMyZTk0ZSIsInR5cGUiOiJyZWZyZXNoIn0.U2OrV2T1TXG_FKz834MGOO8wW71OT5ewvZ2-NSef0s0	2026-11-24 12:21:05.899778+05:30	2026-11-17 12:21:05.470788+05:30	t
2a1af3e8-ff48-439e-b360-c343246385aa	f7435b23-770c-4444-8b90-eee5ff4645bf	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3OTU1MDMxMTEsInN1YiI6ImY3NDM1YjIzLTc3MGMtNDQ0NC04YjkwLWVlZTVmZjQ2NDViZiIsInR5cGUiOiJyZWZyZXNoIn0.lW9wgMXpw34ThdrSwS3IwfVT96lsV7a0Zr0xVLPg1DA	2026-11-24 12:21:51.181945+05:30	2026-11-17 12:21:51.028286+05:30	t
40e044be-32de-4400-82e1-3aaa0c4f7679	f7435b23-770c-4444-8b90-eee5ff4645bf	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3OTU1MDkxMzcsInN1YiI6ImY3NDM1YjIzLTc3MGMtNDQ0NC04YjkwLWVlZTVmZjQ2NDViZiIsInR5cGUiOiJyZWZyZXNoIn0.KAxCkT8DsEKQJFvC3TSMSdoNBmXw4svfKvTQ97iQHIg	2026-11-24 14:02:17.462989+05:30	2026-11-17 14:02:17.405825+05:30	f
94af484d-0c3a-4e61-858b-939822488384	f7435b23-770c-4444-8b90-eee5ff4645bf	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3OTU1MTM0ODIsInN1YiI6ImY3NDM1YjIzLTc3MGMtNDQ0NC04YjkwLWVlZTVmZjQ2NDViZiIsInR5cGUiOiJyZWZyZXNoIn0.WZhcSN2LkrykhgOjv6uoDgSxEp6MHtZXlmVRnzTy7_g	2026-11-24 15:14:42.834937+05:30	2026-11-17 15:14:42.797411+05:30	f
20bc311d-36c5-460b-b07b-fdd1c4f30a99	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3OTU1MTQwMTAsInN1YiI6ImY1OTcyZWU4LTBhZGYtNGExNi04N2Q5LWJmZTk4NzhiMmM4MCIsInR5cGUiOiJyZWZyZXNoIn0.Do1is9aKrtsK4xQNbmIXGvn4lEtTFYZPDfovDFpyc18	2026-11-24 15:23:30.673346+05:30	2026-11-17 15:23:30.551957+05:30	t
3f317499-74c5-4238-8ec6-3946495fdd86	f7435b23-770c-4444-8b90-eee5ff4645bf	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3OTU1MDkxNDIsInN1YiI6ImY3NDM1YjIzLTc3MGMtNDQ0NC04YjkwLWVlZTVmZjQ2NDViZiIsInR5cGUiOiJyZWZyZXNoIn0.leuqbmujFZpxvHlaP6PCLMB0zVBW4PJAEgT0nFkf2zs	2026-11-24 14:02:22.317597+05:30	2026-11-17 14:02:21.988365+05:30	t
0756e3d2-5e7d-4d35-ae27-0c6715e59e6f	f7435b23-770c-4444-8b90-eee5ff4645bf	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3OTU1MTM0ODMsInN1YiI6ImY3NDM1YjIzLTc3MGMtNDQ0NC04YjkwLWVlZTVmZjQ2NDViZiIsInR5cGUiOiJyZWZyZXNoIn0.GN1l56k08z_oOddc7CDEjIiE0tf8sLe80r8ajTcrK40	2026-11-24 15:14:43.230679+05:30	2026-11-17 15:14:42.804834+05:30	f
24b978ed-b34c-479e-958b-7dfe43de3cd0	f7435b23-770c-4444-8b90-eee5ff4645bf	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3OTU1MTM4ODksInN1YiI6ImY3NDM1YjIzLTc3MGMtNDQ0NC04YjkwLWVlZTVmZjQ2NDViZiIsInR5cGUiOiJyZWZyZXNoIn0.V9Znu-FKduEr9aGdLmclOq2Eby8DHw8t4KprQ7sUHpE	2026-11-24 15:21:29.228813+05:30	2026-11-17 15:21:29.089684+05:30	t
417d5baa-60bf-4df7-b64a-9f8f1c707e18	e89a37ab-5397-4c64-ab5e-82da72c25325	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3OTU1MTM5MzIsInN1YiI6ImU4OWEzN2FiLTUzOTctNGM2NC1hYjVlLTgyZGE3MmMyNTMyNSIsInR5cGUiOiJyZWZyZXNoIn0.jf7MWbuci3sTXX_QzQpt4SNGA296YUTZdYkFNh5_zdY	2026-11-24 15:22:12.633654+05:30	2026-11-17 15:22:12.488362+05:30	t
f03d92f6-5e8f-4a41-b343-48de6e0ba0f3	f7435b23-770c-4444-8b90-eee5ff4645bf	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3OTU1MTM5NDUsInN1YiI6ImY3NDM1YjIzLTc3MGMtNDQ0NC04YjkwLWVlZTVmZjQ2NDViZiIsInR5cGUiOiJyZWZyZXNoIn0.O7o8NBx-jRJK_LhEiCPMi17mI-k3EZEFKRPLEoilscs	2026-11-24 15:22:25.44363+05:30	2026-11-17 15:22:25.329235+05:30	t
6dd26960-4d49-4e6d-950c-0ca11fea7313	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3OTU1MTc3OTgsInN1YiI6ImY1OTcyZWU4LTBhZGYtNGExNi04N2Q5LWJmZTk4NzhiMmM4MCIsInR5cGUiOiJyZWZyZXNoIn0.bgSArf-JZ6V4yIqJpGgnPpgZKXT8tAMD6ZyFxbdn7L4	2026-11-24 16:26:38.806798+05:30	2026-11-17 16:26:38.698557+05:30	f
08239b6f-fd03-47c2-b381-672eb26b2164	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3OTU1MTc5MTcsInN1YiI6ImY1OTcyZWU4LTBhZGYtNGExNi04N2Q5LWJmZTk4NzhiMmM4MCIsInR5cGUiOiJyZWZyZXNoIn0.UIit6vPWxZZZE2C82_iAYDXXvgDGiyIhlf6FmEZ2Uck	2026-11-24 16:28:37.601749+05:30	2026-11-17 16:28:37.482782+05:30	t
77d57c94-8f2b-471a-8145-f065276470e8	1441fd94-953f-4c4e-8abf-ed87602868c3	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3OTU1MTkwOTcsInN1YiI6IjE0NDFmZDk0LTk1M2YtNGM0ZS04YWJmLWVkODc2MDI4NjhjMyIsInR5cGUiOiJyZWZyZXNoIn0.jmtp0EtsUDlp8lVXJlvwgjv0GP4uqBJjClNSNizu_ac	2026-11-24 16:48:17.590748+05:30	2026-11-17 16:48:17.483826+05:30	t
c9d24699-1742-4b5f-856e-7d7b4fd20654	bc5f86c0-5a6f-4193-9e52-befc3fea8828	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3OTU1MTkxOTYsInN1YiI6ImJjNWY4NmMwLTVhNmYtNDE5My05ZTUyLWJlZmMzZmVhODgyOCIsInR5cGUiOiJyZWZyZXNoIn0.UNzDy45BhbWFuzfDR-pMzhiDIEObHFKOnK_80XpBQWw	2026-11-24 16:49:56.149288+05:30	2026-11-17 16:49:55.978108+05:30	t
86f8948a-1fe7-4b27-8f1f-4bfbd5dab834	1441fd94-953f-4c4e-8abf-ed87602868c3	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3OTU1MTkyODQsInN1YiI6IjE0NDFmZDk0LTk1M2YtNGM0ZS04YWJmLWVkODc2MDI4NjhjMyIsInR5cGUiOiJyZWZyZXNoIn0.wYZAusqG28BobAxBRZZEZNN0_0CxZpdc_ZeAY2bQ0v8	2026-11-24 16:51:24.879806+05:30	2026-11-17 16:51:24.768982+05:30	t
1a2e996b-7387-40ca-af4d-afc37e40803f	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3OTU1MjI1NDIsInN1YiI6ImY1OTcyZWU4LTBhZGYtNGExNi04N2Q5LWJmZTk4NzhiMmM4MCIsInR5cGUiOiJyZWZyZXNoIn0.no8PIE_Fk2nyvXcUirSimXzUh48mtDgGc5DyMpY8-bA	2026-11-24 17:45:42.16196+05:30	2026-11-17 17:45:42.045899+05:30	f
2f1eb559-a71a-4236-b552-d83f39f481a2	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3OTU1MjI1NDQsInN1YiI6ImY1OTcyZWU4LTBhZGYtNGExNi04N2Q5LWJmZTk4NzhiMmM4MCIsInR5cGUiOiJyZWZyZXNoIn0.5W_xJg7lCC3V1ak_wI4n2h7Lzk09Phd-FQzuxoZB__c	2026-11-24 17:45:44.618001+05:30	2026-11-17 17:45:44.498564+05:30	f
cc8adf2d-47f0-4798-a667-8ccf56738f99	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3OTU1MjI1NTEsInN1YiI6ImY1OTcyZWU4LTBhZGYtNGExNi04N2Q5LWJmZTk4NzhiMmM4MCIsInR5cGUiOiJyZWZyZXNoIn0.RkC-ByFicK4RLNeaKxaCHLZWWGUWs8ES-lxwtANYAPA	2026-11-24 17:45:51.586786+05:30	2026-11-17 17:45:51.438869+05:30	f
f014274e-9477-446d-9933-d7c8678a5029	1441fd94-953f-4c4e-8abf-ed87602868c3	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3OTU1MjA5NzQsInN1YiI6IjE0NDFmZDk0LTk1M2YtNGM0ZS04YWJmLWVkODc2MDI4NjhjMyIsInR5cGUiOiJyZWZyZXNoIn0.xGsv_8XhJr0md8pidukskN2sIRRJELZGDRewqFLnXYc	2026-11-24 17:19:34.17469+05:30	2026-11-17 17:19:34.026448+05:30	t
fd756dff-49aa-4296-b13c-c30a3a5eb33c	1441fd94-953f-4c4e-8abf-ed87602868c3	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3OTU1NzYyNzcsInN1YiI6IjE0NDFmZDk0LTk1M2YtNGM0ZS04YWJmLWVkODc2MDI4NjhjMyIsInR5cGUiOiJyZWZyZXNoIn0.IOw3ayXa5cLhOK-ewF34L2kwib8WTOR9Scfrj29ITTg	2026-11-25 08:41:17.242259+05:30	2026-11-18 08:41:17.223563+05:30	f
f7ce9af4-b2fb-49e7-b2dc-6c818d60539a	1441fd94-953f-4c4e-8abf-ed87602868c3	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3OTU1NzYyODIsInN1YiI6IjE0NDFmZDk0LTk1M2YtNGM0ZS04YWJmLWVkODc2MDI4NjhjMyIsInR5cGUiOiJyZWZyZXNoIn0.IIcEXZNz7iaHH6ZvYlVSipTIqK9JGEAl9h0Ec1E_U-M	2026-11-25 08:41:22.402385+05:30	2026-11-18 08:41:22.064431+05:30	t
af4cee3d-022c-4262-b8df-0c2110add02f	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3OTU1NzY3NTEsInN1YiI6ImY1OTcyZWU4LTBhZGYtNGExNi04N2Q5LWJmZTk4NzhiMmM4MCIsInR5cGUiOiJyZWZyZXNoIn0.Enezg9DRozqEIxmi2ee9QGQPrPA6iTsmvd4RNT3e1_w	2026-11-25 08:49:11.332203+05:30	2026-11-18 08:49:11.199994+05:30	f
29546fe5-8f7d-42f5-8b2e-7581db0e73f8	1441fd94-953f-4c4e-8abf-ed87602868c3	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3OTU1ODY4OTIsInN1YiI6IjE0NDFmZDk0LTk1M2YtNGM0ZS04YWJmLWVkODc2MDI4NjhjMyIsInR5cGUiOiJyZWZyZXNoIn0.RBbQCb8FnglSmSBDRLYjb-ngTAwcv8M8Ht3l_qBRTao	2026-11-25 11:38:12.387629+05:30	2026-11-18 11:38:12.133845+05:30	f
9480a1f1-5e8c-4b45-881d-e2522859975b	1441fd94-953f-4c4e-8abf-ed87602868c3	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3OTU2MDE5MDQsInN1YiI6IjE0NDFmZDk0LTk1M2YtNGM0ZS04YWJmLWVkODc2MDI4NjhjMyIsInR5cGUiOiJyZWZyZXNoIn0.JxAKqNlviI_Vnmh8F8MHohty9yQdWHNL44v3lO-dRzM	2026-11-25 15:48:24.118027+05:30	2026-11-18 15:48:23.943266+05:30	t
6a16ab26-d82f-4589-b723-990d738d5f67	1441fd94-953f-4c4e-8abf-ed87602868c3	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3OTU1ODAxMzQsInN1YiI6IjE0NDFmZDk0LTk1M2YtNGM0ZS04YWJmLWVkODc2MDI4NjhjMyIsInR5cGUiOiJyZWZyZXNoIn0.7gR9AI2sMiSzeeeiMweZjcJGIwFY3Og_v0FHBN_UqLg	2026-11-25 09:45:34.40286+05:30	2026-11-18 09:45:34.195904+05:30	t
c32f17c6-459a-4f13-9f19-13b7f08a47a4	1441fd94-953f-4c4e-8abf-ed87602868c3	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3OTU1ODY4OTMsInN1YiI6IjE0NDFmZDk0LTk1M2YtNGM0ZS04YWJmLWVkODc2MDI4NjhjMyIsInR5cGUiOiJyZWZyZXNoIn0.IkLjGWqwCXriWx9Xx2_JKXcxyDph6vwzXQ00Uj0lWdo	2026-11-25 11:38:13.148413+05:30	2026-11-18 11:38:12.140901+05:30	f
b0a0c543-27bd-4310-8e78-1184e04507a0	1441fd94-953f-4c4e-8abf-ed87602868c3	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3OTU1ODY4OTksInN1YiI6IjE0NDFmZDk0LTk1M2YtNGM0ZS04YWJmLWVkODc2MDI4NjhjMyIsInR5cGUiOiJyZWZyZXNoIn0.hYWqETSLCI76rvtSd0Z5De8rxh9hl0s3gxV934XdNyA	2026-11-25 11:38:19.082381+05:30	2026-11-18 11:38:18.873086+05:30	t
4f75d115-5ba6-44d5-af19-01e9dff4e777	1441fd94-953f-4c4e-8abf-ed87602868c3	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3OTU2MDE5MDAsInN1YiI6IjE0NDFmZDk0LTk1M2YtNGM0ZS04YWJmLWVkODc2MDI4NjhjMyIsInR5cGUiOiJyZWZyZXNoIn0.8HjiSiaImDENMyjd5OZ7gnvMDkcgpXk3D9R9uQq_ahY	2026-11-25 15:48:20.746826+05:30	2026-11-18 15:48:20.689021+05:30	f
063cc046-a18b-4c74-8191-0d7a4763e68d	1441fd94-953f-4c4e-8abf-ed87602868c3	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3OTU2MDcyNjgsInN1YiI6IjE0NDFmZDk0LTk1M2YtNGM0ZS04YWJmLWVkODc2MDI4NjhjMyIsInR5cGUiOiJyZWZyZXNoIn0.6ZOe5gRaVAWZ_VyQxwf95lN5HK7Ys3ast45CDBnL6Gg	2026-11-25 17:17:48.934711+05:30	2026-11-18 17:17:48.884982+05:30	t
76f4d8e3-3950-46f0-bd66-62467713ee42	1441fd94-953f-4c4e-8abf-ed87602868c3	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3OTU2NjIwMDUsInN1YiI6IjE0NDFmZDk0LTk1M2YtNGM0ZS04YWJmLWVkODc2MDI4NjhjMyIsInR5cGUiOiJyZWZyZXNoIn0.SVV9aJOWIxd5tIxe-ANPxy__OsLiZM5LO71SQQR7JI0	2026-11-26 08:30:05.205349+05:30	2026-11-19 08:30:05.11725+05:30	f
186501a6-0b51-4a86-bb80-82125fe07577	1441fd94-953f-4c4e-8abf-ed87602868c3	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3OTU2NzEyMzgsInN1YiI6IjE0NDFmZDk0LTk1M2YtNGM0ZS04YWJmLWVkODc2MDI4NjhjMyIsInR5cGUiOiJyZWZyZXNoIn0.yJuBuQ6WgmiUpnJxryJ-PFs536uGWeBa3aarFCEo4_0	2026-11-26 11:03:58.52662+05:30	2026-11-19 11:03:58.29449+05:30	t
7d4444da-cc3f-47b0-a7b1-de132258c227	1441fd94-953f-4c4e-8abf-ed87602868c3	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3OTU2NjMxMDcsInN1YiI6IjE0NDFmZDk0LTk1M2YtNGM0ZS04YWJmLWVkODc2MDI4NjhjMyIsInR5cGUiOiJyZWZyZXNoIn0.4xrSeg6zFb6qdo_ddzhReXuKE1HCJ0CxMChlC9-t2Gg	2026-11-26 08:48:27.293019+05:30	2026-11-19 08:48:27.04924+05:30	t
2a796df0-4223-4115-8d75-85cd5c012727	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3OTU2NjQyOTQsInN1YiI6ImY1OTcyZWU4LTBhZGYtNGExNi04N2Q5LWJmZTk4NzhiMmM4MCIsInR5cGUiOiJyZWZyZXNoIn0.ZOI3pyVrJVza8Zy-MXg9SGNyPkMnCXe2ZF2F-Kr66IE	2026-11-26 09:08:14.760166+05:30	2026-11-19 09:08:14.582838+05:30	f
613e0f4b-8a2f-4669-a0b3-29d0de388943	1441fd94-953f-4c4e-8abf-ed87602868c3	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3OTU2NzQ5OTEsInN1YiI6IjE0NDFmZDk0LTk1M2YtNGM0ZS04YWJmLWVkODc2MDI4NjhjMyIsInR5cGUiOiJyZWZyZXNoIn0.1JXPjRCbpelcbln6fvlTrMBLh_nY7H_eoLDSH5Ac9JY	2026-11-26 12:06:31.963596+05:30	2026-11-19 12:06:31.917018+05:30	f
b224f3a0-9268-4a69-a49c-84af2f055cda	1441fd94-953f-4c4e-8abf-ed87602868c3	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3OTU2NzQ5OTYsInN1YiI6IjE0NDFmZDk0LTk1M2YtNGM0ZS04YWJmLWVkODc2MDI4NjhjMyIsInR5cGUiOiJyZWZyZXNoIn0.1s5LFT67YANbTjC2Ibc-nWmqn6xQwXYnnR8HifRh5og	2026-11-26 12:06:36.761775+05:30	2026-11-19 12:06:36.431588+05:30	t
d1c8cdcd-b29c-41b6-a792-85914b21d73b	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3OTU2ODEzMTYsInN1YiI6ImY1OTcyZWU4LTBhZGYtNGExNi04N2Q5LWJmZTk4NzhiMmM4MCIsInR5cGUiOiJyZWZyZXNoIn0.bEkg8trFeC7IBcAoLTKW-WwVFsokFuBkqNYqaf3sFg4	2026-11-26 13:51:56.84616+05:30	2026-11-19 13:51:56.783344+05:30	f
e325ebaf-9434-4a94-8572-2bde48b39e64	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3OTYxODMwNTksInN1YiI6ImY1OTcyZWU4LTBhZGYtNGExNi04N2Q5LWJmZTk4NzhiMmM4MCIsInR5cGUiOiJyZWZyZXNoIn0.4eKwl9o7FEGjyfHxoIor9BE3QggaFizVleqk7Rms6eY	2026-12-02 09:14:19.932098+05:30	2026-11-25 09:14:19.75318+05:30	t
ab0d457c-a8a4-46c3-86c2-359b972dbf18	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3OTYxODgwNjIsInN1YiI6ImY1OTcyZWU4LTBhZGYtNGExNi04N2Q5LWJmZTk4NzhiMmM4MCIsInR5cGUiOiJyZWZyZXNoIn0.EcfkurYgkFefKn5EOCaIGdsR-u_84hR1-CwVjwK8gCM	2026-12-02 10:37:42.888121+05:30	2026-11-25 10:37:42.852529+05:30	f
7c63ffc4-64ee-4922-8cff-2ce340a08544	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3OTU2ODEzMTcsInN1YiI6ImY1OTcyZWU4LTBhZGYtNGExNi04N2Q5LWJmZTk4NzhiMmM4MCIsInR5cGUiOiJyZWZyZXNoIn0.E_KlnuhIHQIMl88XsUhcguppmutVC0xZFW41STFPPuY	2026-11-26 13:51:57.253463+05:30	2026-11-19 13:51:56.80573+05:30	f
dfbb3853-b4dd-49f9-be10-47d319d1107c	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3OTU2Nzc1NzQsInN1YiI6ImY1OTcyZWU4LTBhZGYtNGExNi04N2Q5LWJmZTk4NzhiMmM4MCIsInR5cGUiOiJyZWZyZXNoIn0.G5hc3lAXNsK6TMzlLlyv4E-ifWZxEBiPHLSZBboxpts	2026-11-26 12:49:34.059969+05:30	2026-11-19 12:49:29.068925+05:30	t
86708455-e330-4ef7-b19e-8a805177019c	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3OTU2ODEzMTgsInN1YiI6ImY1OTcyZWU4LTBhZGYtNGExNi04N2Q5LWJmZTk4NzhiMmM4MCIsInR5cGUiOiJyZWZyZXNoIn0.Yv5b-5_kilXv2RLbOKi3-EmKm7m-pB-DnIj6gKriw88	2026-11-26 13:51:58.192991+05:30	2026-11-19 13:51:56.817535+05:30	f
05ff0912-b7ae-4415-8ce6-a1e3d7e3b7c1	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3OTU2ODEzMjIsInN1YiI6ImY1OTcyZWU4LTBhZGYtNGExNi04N2Q5LWJmZTk4NzhiMmM4MCIsInR5cGUiOiJyZWZyZXNoIn0.ifLOkCpEuzFJKEODU8Sr3gLbZelO-G3B2bz-uhwl4r8	2026-11-26 13:52:02.416071+05:30	2026-11-19 13:52:02.251831+05:30	f
efd43947-61f9-4506-82dd-6ba27a9a8921	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3OTU2ODQ1MTQsInN1YiI6ImY1OTcyZWU4LTBhZGYtNGExNi04N2Q5LWJmZTk4NzhiMmM4MCIsInR5cGUiOiJyZWZyZXNoIn0.wH2oaj6nEiZhUTj7gJ4LCnHV2lZi3gptxUg6aBkjOr4	2026-11-26 14:45:14.426253+05:30	2026-11-19 14:45:14.273373+05:30	t
12390eaa-9a99-4451-ab1b-3e6d6c3b0aed	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3OTU2OTAzMDYsInN1YiI6ImY1OTcyZWU4LTBhZGYtNGExNi04N2Q5LWJmZTk4NzhiMmM4MCIsInR5cGUiOiJyZWZyZXNoIn0.Gn6eNu2OzZYxTYG6_askVQr67TkaGQCHALt3qpAkUwI	2026-11-26 16:21:46.2071+05:30	2026-11-19 16:21:46.165569+05:30	f
5357e5d3-617e-4ad7-956b-b7b84fcfe4cd	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3OTU2OTAzMTAsInN1YiI6ImY1OTcyZWU4LTBhZGYtNGExNi04N2Q5LWJmZTk4NzhiMmM4MCIsInR5cGUiOiJyZWZyZXNoIn0.3y4Zbh-5pKi1J0HOZMHLPtcRTKTmZgRvby2LNGFG3CA	2026-11-26 16:21:50.13868+05:30	2026-11-19 16:21:49.95814+05:30	t
0cd634d1-aeca-4bd8-8ae1-4fbaf706a8e4	1441fd94-953f-4c4e-8abf-ed87602868c3	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3OTU2OTAzNzMsInN1YiI6IjE0NDFmZDk0LTk1M2YtNGM0ZS04YWJmLWVkODc2MDI4NjhjMyIsInR5cGUiOiJyZWZyZXNoIn0.AwR3ceJ9-x2RXrilGl_8e1c84KpTO9ayJHoEwairwN4	2026-11-26 16:22:53.995304+05:30	2026-11-19 16:22:53.803889+05:30	f
9ef26912-d99c-4d16-bea8-b2f77ebd2e85	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3OTYxMjMzODksInN1YiI6ImY1OTcyZWU4LTBhZGYtNGExNi04N2Q5LWJmZTk4NzhiMmM4MCIsInR5cGUiOiJyZWZyZXNoIn0.I8rr2aU9smq9nHiXtCaXFs13eIeG11mbc0cgzNrno7w	2026-12-01 16:39:49.610054+05:30	2026-11-24 16:39:49.402265+05:30	t
c60864ad-729c-441e-8af4-010457f09723	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3OTYxMjcwMDIsInN1YiI6ImY1OTcyZWU4LTBhZGYtNGExNi04N2Q5LWJmZTk4NzhiMmM4MCIsInR5cGUiOiJyZWZyZXNoIn0.3aPEnnLRj24FFQ-liA7F5bBtXw19ke69Qf30tKB9wlY	2026-12-01 17:40:02.388286+05:30	2026-11-24 17:40:02.359252+05:30	t
eedf1937-b8e3-4bb8-a74f-d2403d31a6a0	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3OTYxODMwNTUsInN1YiI6ImY1OTcyZWU4LTBhZGYtNGExNi04N2Q5LWJmZTk4NzhiMmM4MCIsInR5cGUiOiJyZWZyZXNoIn0.K68xj-YZDQir6q6a60065mxDyPLcKFc-wfAH9Hk4zUA	2026-12-02 09:14:15.288965+05:30	2026-11-25 09:14:15.179912+05:30	f
50b2efda-61c7-405c-80c8-927aaefe2d51	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3OTYxOTE3MDcsInN1YiI6ImY1OTcyZWU4LTBhZGYtNGExNi04N2Q5LWJmZTk4NzhiMmM4MCIsInR5cGUiOiJyZWZyZXNoIn0.tnJivlZBemM3HO6XA-sn2VtGF-8NIVjSKPhboyIucmE	2026-12-02 11:38:27.751854+05:30	2026-11-25 11:38:27.564815+05:30	t
ec1a3e68-796a-4459-9e17-b930322fcff4	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3OTYxOTA1ODgsInN1YiI6ImY1OTcyZWU4LTBhZGYtNGExNi04N2Q5LWJmZTk4NzhiMmM4MCIsInR5cGUiOiJyZWZyZXNoIn0.XY5J9zNbbOMds2JgY2LoIj_U3dekzo4RjI-hooRJ2I8	2026-12-02 11:19:48.153042+05:30	2026-11-25 11:19:48.03998+05:30	f
1e299737-7441-4ea7-b3e4-502777b6185a	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3OTYxOTE3MDMsInN1YiI6ImY1OTcyZWU4LTBhZGYtNGExNi04N2Q5LWJmZTk4NzhiMmM4MCIsInR5cGUiOiJyZWZyZXNoIn0.zWaGf6U_PNkCStlbvYrK2PvvaWHLCr8m362MHmyRhAA	2026-12-02 11:38:23.387841+05:30	2026-11-25 11:38:23.286039+05:30	f
66fd50f2-9696-4c82-9c53-6f3929d6c09f	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3OTYxOTIwNjIsInN1YiI6ImY1OTcyZWU4LTBhZGYtNGExNi04N2Q5LWJmZTk4NzhiMmM4MCIsInR5cGUiOiJyZWZyZXNoIn0.EzDE-2buNMnS1LkAsc4zr1fkZd0GUQB07jt3p4HYKtk	2026-12-02 11:44:22.185373+05:30	2026-11-25 11:44:22.060076+05:30	t
3737a29d-3d61-4c77-9a97-10e881bf6102	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3OTYxODgwNjYsInN1YiI6ImY1OTcyZWU4LTBhZGYtNGExNi04N2Q5LWJmZTk4NzhiMmM4MCIsInR5cGUiOiJyZWZyZXNoIn0.Ismm6FTO_gnZPAN7uWFqaTEViA6Iij01wNyJeiTXlv8	2026-12-02 10:37:46.933376+05:30	2026-11-25 10:37:46.795802+05:30	t
d7600b0f-9850-40e6-ba8e-392ccedea072	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3OTYxOTE3MDQsInN1YiI6ImY1OTcyZWU4LTBhZGYtNGExNi04N2Q5LWJmZTk4NzhiMmM4MCIsInR5cGUiOiJyZWZyZXNoIn0.Cyl_zWgwiGNBeS6X9PauOz49twRcB96ZgN208hunhRk	2026-12-02 11:38:24.08975+05:30	2026-11-25 11:38:23.381391+05:30	f
8c8fc04b-bd45-4017-95b7-5501147e8aa5	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3OTYxOTU2NjUsInN1YiI6ImY1OTcyZWU4LTBhZGYtNGExNi04N2Q5LWJmZTk4NzhiMmM4MCIsInR5cGUiOiJyZWZyZXNoIn0.ee70ysWxDKUT4Cye3j0Jpz-sFllIK213YhrFSPuiTjw	2026-12-02 12:44:25.747843+05:30	2026-11-25 12:44:25.702816+05:30	f
88fabb93-df06-48e4-909e-a62760441adc	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3OTYxOTU2NjksInN1YiI6ImY1OTcyZWU4LTBhZGYtNGExNi04N2Q5LWJmZTk4NzhiMmM4MCIsInR5cGUiOiJyZWZyZXNoIn0.tup50-oa9jeJwQAoCmTPCJ2goDaOlsiwLoqWuVvCgAo	2026-12-02 12:44:29.399463+05:30	2026-11-25 12:44:29.234604+05:30	t
4e1b9c4d-0ea4-46e9-902c-0bc7e5e27487	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3OTYyMDA4NjMsInN1YiI6ImY1OTcyZWU4LTBhZGYtNGExNi04N2Q5LWJmZTk4NzhiMmM4MCIsInR5cGUiOiJyZWZyZXNoIn0.RVXbezZ9Fdts-gu01QtNV8RPlcShBh3rr0YgFKFL7Xg	2026-12-02 14:11:03.432119+05:30	2026-11-25 14:11:03.416455+05:30	f
6036877b-06b5-49e7-a623-451750353fd3	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHAiOjE3OTYyMDMyMDAsInN1YiI6ImY1OTcyZWU4LTBhZGYtNGExNi04N2Q5LWJmZTk4NzhiMmM4MCIsInR5cGUiOiJyZWZyZXNoIn0.BL6BOw-89IUIN35CBZnkt4h54TpQCAMEJnRHZZiuU5g	2026-12-02 14:50:00.924158+05:30	2026-11-25 14:50:00.802605+05:30	f
\.


--
-- Data for Name: report_exports; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.report_exports (id, organization_id, requested_by, report_type, format, storage_path, status, created_at, completed_at) FROM stdin;
388b7b96-1f21-4b63-be50-e4be57c08fc8	2abb8ee0-aad5-480f-a1cc-6f05d67ca3a4	5962899f-f6bf-4c82-897d-bc409cfb4359	ApplicationUsage	PDF	exports/pending_47db9d58a5684e688e1e18d33af94f90.pdf	Pending	2026-08-20 10:11:22.687038+05:30	\N
41f94d96-efdc-4af5-ac76-069949750622	2abb8ee0-aad5-480f-a1cc-6f05d67ca3a4	5962899f-f6bf-4c82-897d-bc409cfb4359	ApplicationUsage	PDF	exports/ApplicationUsage_41f94d96-efdc-4af5-ac76-069949750622.pdf	Completed	2026-08-20 10:31:38.139146+05:30	2026-08-20 10:31:40.0533+05:30
e749f274-8788-4985-8480-63371ccc804c	2abb8ee0-aad5-480f-a1cc-6f05d67ca3a4	5962899f-f6bf-4c82-897d-bc409cfb4359	ApplicationUsage	PDF	exports/ApplicationUsage_e749f274-8788-4985-8480-63371ccc804c.pdf	Completed	2026-08-20 10:34:17.193118+05:30	2026-08-20 10:34:19.032319+05:30
76e628cf-4913-4dd1-bd31-eb903ac64732	2abb8ee0-aad5-480f-a1cc-6f05d67ca3a4	5962899f-f6bf-4c82-897d-bc409cfb4359	ApplicationUsage	PDF	exports/ApplicationUsage_76e628cf-4913-4dd1-bd31-eb903ac64732.pdf	Completed	2026-08-20 10:35:51.584425+05:30	2026-08-20 10:35:54.446269+05:30
\.


--
-- Data for Name: screenshots; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.screenshots (id, device_id, user_identity, captured_at, storage_path, file_size_bytes, trigger_type, blur_level) FROM stdin;
cbe71912-ce56-44c0-96fe-cbfdbf5c722d	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	2026-08-05 17:36:53.409986+05:30	screenshots/acdec274-0041-4d9c-a441-23aa65f6f558/2026-08-05/12-06-53_62a1784c.jpg	80161	Interval	0
96a195b6-4c98-4e9b-bb6d-5c7966cb8a4f	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	2026-08-05 17:37:03.743782+05:30	screenshots/acdec274-0041-4d9c-a441-23aa65f6f558/2026-08-05/12-07-03_c5149f5c.jpg	79677	Interval	0
6f38cf0c-7a31-4140-b030-f6017a68af78	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	2026-08-05 17:46:53.436052+05:30	screenshots/acdec274-0041-4d9c-a441-23aa65f6f558/2026-08-05/12-16-53_fa196ad4.jpg	82931	Interval	0
2ea2626d-f813-4b14-9114-aee96e7c821d	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	2026-08-05 17:47:03.729843+05:30	screenshots/acdec274-0041-4d9c-a441-23aa65f6f558/2026-08-05/12-17-03_b32fbd9e.jpg	82931	Interval	0
7fb90c10-8d28-4509-af36-5f5c5da155c5	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	2026-08-05 17:56:54.503555+05:30	screenshots/acdec274-0041-4d9c-a441-23aa65f6f558/2026-08-05/12-26-54_8e485e3d.jpg	25827	Interval	0
2b99b0e5-fe69-49cb-8350-9400f0b35fd6	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	2026-08-05 17:57:04.773165+05:30	screenshots/acdec274-0041-4d9c-a441-23aa65f6f558/2026-08-05/12-27-04_1f8ee96d.jpg	25827	Interval	0
35aa08b3-e021-4eb7-8665-2d410240ccc3	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	2026-08-05 18:06:55.440877+05:30	screenshots/acdec274-0041-4d9c-a441-23aa65f6f558/2026-08-05/12-36-55_a373187b.jpg	25827	Interval	0
bf52c6c3-4aa6-41ca-a91e-92a64711e196	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	2026-08-05 18:07:05.789399+05:30	screenshots/acdec274-0041-4d9c-a441-23aa65f6f558/2026-08-05/12-37-05_98dd5a63.jpg	25827	Interval	0
ed031469-68f4-4c45-91a4-c9ce667d624f	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	2026-08-06 10:10:52.881472+05:30	screenshots/acdec274-0041-4d9c-a441-23aa65f6f558/2026-08-06/04-40-52_1fff0c05.jpg	78627	Interval	0
2f243cec-986c-4eb7-b5fb-55d203b0a1a1	acdec274-0041-4d9c-a441-23aa65f6f558	Prasanth	2026-08-06 10:20:53.143097+05:30	screenshots/acdec274-0041-4d9c-a441-23aa65f6f558/2026-08-06/04-50-53_b545979b.jpg	73172	Interval	0
742d6410-1139-4591-8bd5-1447c37b874c	acdec274-0041-4d9c-a441-23aa65f6f558	santh	2026-08-06 10:34:49.047781+05:30	screenshots/acdec274-0041-4d9c-a441-23aa65f6f558/2026-08-06/05-04-49_d005943d.jpg	173480	Interval	0
ecb86294-8f37-4e2e-8311-273de4e7a514	acdec274-0041-4d9c-a441-23aa65f6f558	santh	2026-08-06 10:41:27.527345+05:30	screenshots/acdec274-0041-4d9c-a441-23aa65f6f558/2026-08-06/05-11-27_57745f06.jpg	145274	Interval	0
1c68392f-71d3-416b-a3cc-96275d90d26c	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	2026-08-06 12:12:40.534174+05:30	screenshots/dd566c5a-0c9a-427b-9095-f35b8c101834/2026-08-06/06-42-40_39dc93d9.jpg	81531	Interval	0
d923ae37-2710-4eab-9775-8d0a125dacc6	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	2026-08-06 12:25:34.644895+05:30	screenshots/dd566c5a-0c9a-427b-9095-f35b8c101834/2026-08-06/06-55-34_3774255c.jpg	25827	Interval	0
22c1802d-fbc3-4cbf-9eca-cbe8152be492	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	2026-08-06 12:55:00.306203+05:30	screenshots/dd566c5a-0c9a-427b-9095-f35b8c101834/2026-08-06/07-25-00_923b4734.jpg	25827	Interval	0
1edd82c8-2915-477a-a533-e1ec80f0773b	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	2026-08-06 13:05:00.569463+05:30	screenshots/dd566c5a-0c9a-427b-9095-f35b8c101834/2026-08-06/07-35-00_d9dd7586.jpg	25827	Interval	0
66e52ab8-175d-4bf7-9846-ed4fbee861ce	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	2026-08-06 17:47:25.572123+05:30	screenshots/dd566c5a-0c9a-427b-9095-f35b8c101834/2026-08-06/12-17-25_226f03ba.jpg	138796	Interval	0
516ab2ac-b563-4412-ac1e-82cb7d1c7f6a	dd566c5a-0c9a-427b-9095-f35b8c101834	Prasanth	2026-08-06 17:57:26.674751+05:30	screenshots/dd566c5a-0c9a-427b-9095-f35b8c101834/2026-08-06/12-27-26_c39d672e.jpg	73371	Interval	0
6022f9d1-765b-41ca-87b8-14fa3d50279e	f48c33d7-1444-4790-bb55-d7c3f93ce4af	Administrator	2026-08-07 10:20:28.040426+05:30	screenshots/f48c33d7-1444-4790-bb55-d7c3f93ce4af/2026-08-07/04-50-28_1881872f.jpg	314023	Interval	0
a65aed9f-8955-43e9-9c73-05843048b9de	f48c33d7-1444-4790-bb55-d7c3f93ce4af	Administrator	2026-08-07 10:30:28.011551+05:30	screenshots/f48c33d7-1444-4790-bb55-d7c3f93ce4af/2026-08-07/05-00-28_7f5ac66e.jpg	187827	Interval	0
42c70f4f-4f9c-4f52-a926-a644f10703c5	2ac8a959-c72d-418f-9a26-60c58c6b0ef1	santh	2026-08-18 12:04:35.229832+05:30	screenshots/2ac8a959-c72d-418f-9a26-60c58c6b0ef1/2026-08-18/06-34-35_12c63698.jpg	116568	Interval	0
70c48219-064f-4eac-98d9-be430a558491	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	2026-11-19 12:34:42.278938+05:30	screenshots/100c6b6a-1cf8-46c6-b71a-7d46ee8c922e/2026-11-19/07-04-42_047cf75a.jpg	36915	Interval	0
400f1c04-409d-4dbf-8766-8c9b5a396443	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	2026-11-19 12:44:42.275506+05:30	screenshots/100c6b6a-1cf8-46c6-b71a-7d46ee8c922e/2026-11-19/07-14-42_94efeb12.jpg	36915	Interval	0
18a7dfdc-df51-4505-9fa1-f06e061eeb1e	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	2026-11-19 13:55:07.392314+05:30	screenshots/100c6b6a-1cf8-46c6-b71a-7d46ee8c922e/2026-11-19/08-25-07_359f946e.jpg	66603	Interval	0
9273d883-f6cb-4718-8fef-527f6803b9a1	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	2026-11-25 10:47:16.307666+05:30	screenshots/100c6b6a-1cf8-46c6-b71a-7d46ee8c922e/2026-11-25/05-17-16_925e5d45.jpg	36915	Interval	0
91d3ab02-f594-41b6-9e7f-e2bf8947c8d7	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	2026-11-25 10:57:17.300726+05:30	screenshots/100c6b6a-1cf8-46c6-b71a-7d46ee8c922e/2026-11-25/05-27-17_4d243d2e.jpg	36915	Interval	0
288497cb-865e-4b33-9b6c-fee7b6459209	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	2026-11-25 11:07:17.08368+05:30	screenshots/100c6b6a-1cf8-46c6-b71a-7d46ee8c922e/2026-11-25/05-37-17_f8cfcadd.jpg	129285	Interval	0
983cb1fb-51b3-479b-b0be-79a625a8d9f6	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	2026-11-25 11:21:44.110269+05:30	screenshots/100c6b6a-1cf8-46c6-b71a-7d46ee8c922e/2026-11-25/05-51-44_ae9d55ec.jpg	151651	Interval	0
9a0eeb85-cb9e-4b3d-bfdf-0bc193f3846f	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	2026-11-25 11:31:44.357175+05:30	screenshots/100c6b6a-1cf8-46c6-b71a-7d46ee8c922e/2026-11-25/06-01-44_d24e61c9.jpg	25827	Interval	0
24e935ec-ba77-493f-a888-2e4e68da5e98	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	2026-11-25 11:41:44.485891+05:30	screenshots/100c6b6a-1cf8-46c6-b71a-7d46ee8c922e/2026-11-25/06-11-44_c6cca13c.jpg	25827	Interval	0
25ead1c7-b404-472f-aa42-cbe4383c3a5f	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	2026-11-25 11:51:44.622374+05:30	screenshots/100c6b6a-1cf8-46c6-b71a-7d46ee8c922e/2026-11-25/06-21-44_b2703784.jpg	25827	Interval	0
568cc6e3-271e-4d7b-8951-160e8d4baab7	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	2026-11-25 12:01:44.338678+05:30	screenshots/100c6b6a-1cf8-46c6-b71a-7d46ee8c922e/2026-11-25/06-31-44_6badb801.jpg	25827	Interval	0
d069934d-2cf3-490a-9c91-7582859086b7	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	2026-11-25 12:11:45.328629+05:30	screenshots/100c6b6a-1cf8-46c6-b71a-7d46ee8c922e/2026-11-25/06-41-45_52981b66.jpg	25827	Interval	0
2f20f95b-8551-42b2-862f-2c12c2a3a6a9	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	2026-11-25 12:21:45.613797+05:30	screenshots/100c6b6a-1cf8-46c6-b71a-7d46ee8c922e/2026-11-25/06-51-45_290e9e97.jpg	100281	Interval	0
0b4c569f-dcf9-48b5-9c27-38919d53d8c4	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	2026-11-25 12:31:46.38236+05:30	screenshots/100c6b6a-1cf8-46c6-b71a-7d46ee8c922e/2026-11-25/07-01-46_1086fd7c.jpg	25827	Interval	0
00d02ff3-9e0f-46e3-ac3a-2453f0a020e9	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	2026-11-25 12:41:46.420637+05:30	screenshots/100c6b6a-1cf8-46c6-b71a-7d46ee8c922e/2026-11-25/07-11-46_9566d4c4.jpg	25827	Interval	0
a314aca6-621d-4a5c-a2e7-a3c945756ede	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	2026-11-25 14:11:10.537895+05:30	screenshots/100c6b6a-1cf8-46c6-b71a-7d46ee8c922e/2026-11-25/08-41-10_9169bcb4.jpg	72032	Interval	0
c2ecc4ee-ae82-48f8-8e63-716a584cdfff	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	2026-11-25 14:56:40.597744+05:30	screenshots/100c6b6a-1cf8-46c6-b71a-7d46ee8c922e/2026-11-25/09-26-40_55134bbd.jpg	123778	Interval	0
1dc414dc-ec46-48dd-bfeb-d56ef45c9679	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	2026-11-25 15:06:40.600725+05:30	screenshots/100c6b6a-1cf8-46c6-b71a-7d46ee8c922e/2026-11-25/09-36-40_c740a6fe.jpg	71720	Interval	0
5b3ee1bb-42e7-4c36-a379-1fe8469914aa	100c6b6a-1cf8-46c6-b71a-7d46ee8c922e	Administrator	2026-11-25 15:16:40.430506+05:30	screenshots/100c6b6a-1cf8-46c6-b71a-7d46ee8c922e/2026-11-25/09-46-40_9c2991fa.jpg	25827	Interval	0
\.


--
-- Data for Name: sessions; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.sessions (id, user_id, ip_address, user_agent, login_time, logout_time) FROM stdin;
c00fdfd6-0a5f-4e86-a8d7-192e72f7a355	f7435b23-770c-4444-8b90-eee5ff4645bf	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/150.0.0.0 Safari/537.36	2026-07-30 11:05:32.446266+05:30	\N
e0ab156f-4258-4f03-a002-ca6c8443778b	f7435b23-770c-4444-8b90-eee5ff4645bf	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/150.0.0.0 Safari/537.36	2026-07-30 11:05:38.061037+05:30	\N
21ea2552-55cf-49de-b5a0-7b66a1d1e734	f7435b23-770c-4444-8b90-eee5ff4645bf	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	2026-08-05 15:25:20.529278+05:30	\N
e8ab3d54-eec9-4a09-8e97-7986656d83c6	f7435b23-770c-4444-8b90-eee5ff4645bf	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	2026-08-05 15:25:22.731538+05:30	\N
19ef6f94-9461-4725-8bc0-2e8bd849c770	f7435b23-770c-4444-8b90-eee5ff4645bf	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	2026-08-05 15:27:49.88947+05:30	\N
99700ae8-fd18-4cd3-9a17-988f4b2cdd4e	f7435b23-770c-4444-8b90-eee5ff4645bf	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	2026-08-05 15:27:51.869936+05:30	\N
6b2a6876-8b29-4425-b2cd-5d6627435650	f7435b23-770c-4444-8b90-eee5ff4645bf	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	2026-08-05 15:29:50.489657+05:30	\N
8f666de9-e582-4100-91d3-c2da322d44e9	f7435b23-770c-4444-8b90-eee5ff4645bf	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	2026-08-05 15:31:02.452439+05:30	\N
8cb110c4-44c6-4d1f-92a8-f74cffb81a1e	f7435b23-770c-4444-8b90-eee5ff4645bf	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	2026-08-05 15:31:19.919235+05:30	\N
95d99dcc-251a-43e5-998e-efb49157e33d	f7435b23-770c-4444-8b90-eee5ff4645bf	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	2026-08-05 15:32:00.160235+05:30	\N
c3c15f88-a413-4add-accb-f4e836406bb3	f7435b23-770c-4444-8b90-eee5ff4645bf	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	2026-08-05 15:39:29.223319+05:30	\N
33cadafd-4e98-45d0-8ccf-4ec369d51752	f7435b23-770c-4444-8b90-eee5ff4645bf	\N	\N	2026-08-05 16:59:50.145002+05:30	\N
aaeb71f4-a337-493f-bd82-137deadc9c6c	f7435b23-770c-4444-8b90-eee5ff4645bf	\N	\N	2026-08-05 18:08:01.044685+05:30	\N
f9714e58-3cb8-4a35-994a-e770eac4033e	f7435b23-770c-4444-8b90-eee5ff4645bf	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	2026-08-05 18:08:06.920625+05:30	\N
66f3e52c-9e4c-411b-bebb-7b33ff8ea4bf	f7435b23-770c-4444-8b90-eee5ff4645bf	\N	\N	2026-08-06 09:58:12.427549+05:30	\N
441ff724-7ce3-4c85-8604-092e3c4b8dc2	f7435b23-770c-4444-8b90-eee5ff4645bf	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	2026-08-06 09:58:17.948738+05:30	\N
be8f13c1-a313-4e8e-902f-dee5a22e81cb	f7435b23-770c-4444-8b90-eee5ff4645bf	\N	\N	2026-08-06 11:00:36.34619+05:30	\N
f13b5256-009a-401d-b06c-f0962d3b6932	f7435b23-770c-4444-8b90-eee5ff4645bf	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	2026-08-06 11:04:32.091281+05:30	\N
ea461dc9-5b35-4195-bf77-1d4d74131b5b	f7435b23-770c-4444-8b90-eee5ff4645bf	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	2026-08-06 11:50:15.782518+05:30	\N
6b93e60a-58f0-450d-b872-8628877bfe53	5962899f-f6bf-4c82-897d-bc409cfb4359	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	2026-08-06 12:27:48.63232+05:30	\N
f71a23d0-628e-4919-a853-b144c07409c0	e89a37ab-5397-4c64-ab5e-82da72c25325	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	2026-08-06 12:29:07.415508+05:30	\N
33fa21da-91c5-45a4-96be-41e63329382f	f7435b23-770c-4444-8b90-eee5ff4645bf	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	2026-08-06 12:51:15.787775+05:30	\N
3c1e40e3-7725-42d8-98a7-90ac88a0a13b	e89a37ab-5397-4c64-ab5e-82da72c25325	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	2026-08-06 12:53:50.191394+05:30	\N
df63e368-04bc-4c60-97c0-22849ac000be	f7435b23-770c-4444-8b90-eee5ff4645bf	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	2026-08-06 13:02:22.285771+05:30	\N
ef35f56f-da79-4db1-98d4-932840ed8372	e89a37ab-5397-4c64-ab5e-82da72c25325	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	2026-08-06 13:29:34.09179+05:30	\N
ffccf7fe-0df8-4de7-bb05-930450977859	f7435b23-770c-4444-8b90-eee5ff4645bf	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	2026-08-06 13:29:51.734874+05:30	\N
54ebcbf7-3b8a-4c7f-8258-caa3a8c00a85	e89a37ab-5397-4c64-ab5e-82da72c25325	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	2026-08-06 13:29:54.039411+05:30	\N
a1033423-cef9-4365-b813-470097c2ff5e	e89a37ab-5397-4c64-ab5e-82da72c25325	\N	\N	2026-08-06 17:43:29.437625+05:30	\N
dbf09a6f-e250-4b2d-b327-49f8a7efaa1f	e89a37ab-5397-4c64-ab5e-82da72c25325	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	2026-08-06 17:43:33.870348+05:30	\N
f8e11def-307b-4001-9d6c-1b0f318cb0b0	f7435b23-770c-4444-8b90-eee5ff4645bf	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	2026-08-06 17:45:41.198158+05:30	\N
4dcdf950-9058-42b7-8480-6eab01df1fee	f7435b23-770c-4444-8b90-eee5ff4645bf	\N	\N	2026-08-07 10:05:36.10137+05:30	\N
4389dce8-03b1-42ba-855e-13f490c94f7b	e89a37ab-5397-4c64-ab5e-82da72c25325	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	2026-08-07 10:05:39.164764+05:30	\N
8bce0d45-136f-4792-ba3d-e0786118e535	5962899f-f6bf-4c82-897d-bc409cfb4359	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	2026-08-07 10:11:18.155257+05:30	\N
a33ebba1-2891-4d49-8395-b3b21cdd258f	f7435b23-770c-4444-8b90-eee5ff4645bf	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	2026-08-07 10:12:11.406458+05:30	\N
5193dd5e-1971-4b86-8183-3d85985ea410	e89a37ab-5397-4c64-ab5e-82da72c25325	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	2026-08-07 10:13:19.334534+05:30	\N
1a3f3d2f-487a-44e0-a4bf-96133c8bf3fc	a8d0e6ce-3f30-4d63-ac79-26073832e94e	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	2026-08-07 10:15:16.420895+05:30	\N
9ce60d84-1e03-4aa1-bba1-0bd484b6d261	e89a37ab-5397-4c64-ab5e-82da72c25325	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	2026-08-07 10:15:38.382562+05:30	\N
22c0a21f-9b4f-4820-96d1-278d9938f735	a8d0e6ce-3f30-4d63-ac79-26073832e94e	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	2026-08-07 10:16:24.568687+05:30	\N
537a4f97-c13e-4da8-8ac6-0ba12406751c	e89a37ab-5397-4c64-ab5e-82da72c25325	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	2026-08-07 10:16:43.757839+05:30	\N
ffeb33ff-526c-4912-a98c-e69a3fd718ca	f7435b23-770c-4444-8b90-eee5ff4645bf	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	2026-08-07 10:16:56.858321+05:30	\N
4a2b5ff9-384c-49c2-a9b4-667ccf5b5fe0	5962899f-f6bf-4c82-897d-bc409cfb4359	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	2026-08-07 10:17:07.822712+05:30	\N
fb92d261-fc27-4041-affc-a3e71f5f79ca	e89a37ab-5397-4c64-ab5e-82da72c25325	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	2026-08-07 10:21:52.692646+05:30	\N
441c879d-81c3-49ce-8fa1-3aa3c648a32d	5962899f-f6bf-4c82-897d-bc409cfb4359	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	2026-08-07 10:27:23.938861+05:30	\N
47e2ca53-63b9-4b99-80b5-3f00cb97a1f4	e89a37ab-5397-4c64-ab5e-82da72c25325	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	2026-08-07 10:38:41.307677+05:30	\N
9208f9cf-88fd-411b-a738-bf0970533195	e89a37ab-5397-4c64-ab5e-82da72c25325	\N	\N	2026-08-11 12:13:14.167141+05:30	\N
8ee1a5e7-6e45-4ed9-a69f-ba698e18bd74	e89a37ab-5397-4c64-ab5e-82da72c25325	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	2026-08-11 12:13:16.557265+05:30	\N
c10e7df3-50cf-439c-b889-cb48a05d8814	f7435b23-770c-4444-8b90-eee5ff4645bf	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	2026-08-11 12:14:01.999116+05:30	\N
222bdfe2-3326-43a0-b57d-a99cf39a12ed	a8d0e6ce-3f30-4d63-ac79-26073832e94e	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	2026-08-11 12:14:12.357959+05:30	\N
28002dba-51a0-4d69-96d5-f079eff8084d	a8d0e6ce-3f30-4d63-ac79-26073832e94e	\N	\N	2026-08-12 11:53:12.351826+05:30	\N
143e15e3-5590-40e4-94aa-eb7d6d088fce	f7435b23-770c-4444-8b90-eee5ff4645bf	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	2026-08-12 11:53:15.347049+05:30	\N
6fb586eb-1fb1-41ca-96b6-8d4e022a0dd4	67bace90-0ffc-4175-9ff9-ee52ac171afb	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	2026-08-12 11:54:39.372063+05:30	\N
db417725-abfa-42ea-a9d7-4f64d908b8c0	f7435b23-770c-4444-8b90-eee5ff4645bf	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	2026-08-12 11:55:16.794406+05:30	\N
ddfa0114-cac0-41ca-95e1-59713f07c9ee	67bace90-0ffc-4175-9ff9-ee52ac171afb	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	2026-08-12 11:55:39.703718+05:30	\N
015562f0-4aeb-4a5b-b337-8366f60854a9	f7435b23-770c-4444-8b90-eee5ff4645bf	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	2026-08-12 11:57:41.376325+05:30	\N
ca140c0e-24e3-41cb-9b41-160e8bc80100	67bace90-0ffc-4175-9ff9-ee52ac171afb	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	2026-08-12 11:57:54.455589+05:30	\N
61c04b38-72c0-4b0b-926c-8a7c1d497b3d	f7435b23-770c-4444-8b90-eee5ff4645bf	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	2026-08-12 11:58:21.263531+05:30	\N
4410a101-061c-41a8-a9ab-5902b397a1dc	67bace90-0ffc-4175-9ff9-ee52ac171afb	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	2026-08-12 11:58:44.026511+05:30	\N
e6d88b1d-d4c9-4e81-a7bf-d5f34390918d	67bace90-0ffc-4175-9ff9-ee52ac171afb	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	2026-08-13 10:44:48.286902+05:30	\N
d510e868-1a98-4c08-b873-29be3b5d1025	67bace90-0ffc-4175-9ff9-ee52ac171afb	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	2026-08-13 11:51:35.249757+05:30	\N
8847cb53-fb13-40d2-8a65-64f123176752	67bace90-0ffc-4175-9ff9-ee52ac171afb	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	2026-08-13 12:03:10.897605+05:30	\N
9a4ec597-f767-4698-9012-54f946502e77	67bace90-0ffc-4175-9ff9-ee52ac171afb	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	2026-08-13 12:27:25.228693+05:30	\N
1a9e922b-dd23-419d-bf2f-9f4058f03456	67bace90-0ffc-4175-9ff9-ee52ac171afb	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	2026-08-13 12:54:28.248149+05:30	\N
7794ca40-4551-40e8-852c-6892484b1f03	67bace90-0ffc-4175-9ff9-ee52ac171afb	\N	\N	2026-08-18 11:09:52.814105+05:30	\N
6b38f798-918c-4187-96d4-1756fb29c5a3	a8d0e6ce-3f30-4d63-ac79-26073832e94e	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	2026-08-18 11:10:09.29313+05:30	\N
bbcb57b7-ab62-4504-a400-6275f422e9b2	5962899f-f6bf-4c82-897d-bc409cfb4359	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	2026-08-18 11:10:31.528315+05:30	\N
ec18ac73-3400-4f36-a726-c161da861a13	67bace90-0ffc-4175-9ff9-ee52ac171afb	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	2026-08-18 11:10:47.266986+05:30	\N
f120485f-d341-4f3b-a4bb-ab3c6363922b	f7435b23-770c-4444-8b90-eee5ff4645bf	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	2026-08-18 11:37:38.588528+05:30	\N
4d38e9fb-5a8f-4782-ba00-726c88505169	67bace90-0ffc-4175-9ff9-ee52ac171afb	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	2026-08-18 11:43:38.97081+05:30	\N
49b449f9-f9f2-4413-b63d-e6685c1042bd	f7435b23-770c-4444-8b90-eee5ff4645bf	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	2026-08-18 11:47:33.724885+05:30	\N
b1db5144-0516-4a39-a970-84e5f8231d52	5962899f-f6bf-4c82-897d-bc409cfb4359	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	2026-08-18 11:47:52.335576+05:30	\N
dbf383e8-5454-420e-a1f7-6951bc36d5ef	5962899f-f6bf-4c82-897d-bc409cfb4359	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	2026-08-20 09:06:47.590035+05:30	\N
593c7538-0999-4063-9867-50f6192c85b8	5962899f-f6bf-4c82-897d-bc409cfb4359	\N	\N	2026-08-20 10:10:01.442416+05:30	\N
c5ab1137-9e6f-4b8a-953e-0d9b2bfbe3f1	5962899f-f6bf-4c82-897d-bc409cfb4359	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	2026-08-20 10:10:35.053126+05:30	\N
ea06ab0b-3ea4-4c98-b94e-e93efa8c34d1	f7435b23-770c-4444-8b90-eee5ff4645bf	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	2026-08-20 10:49:18.879285+05:30	\N
d8450aca-e6da-4524-94ab-dbd891172aa5	5962899f-f6bf-4c82-897d-bc409cfb4359	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	2026-08-24 10:31:56.518245+05:30	\N
76e7d883-f3e4-47c0-95b1-65884e988c09	5962899f-f6bf-4c82-897d-bc409cfb4359	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	2026-08-24 10:44:40.57923+05:30	\N
82945786-608d-4425-84d5-20c7c474f1f7	5962899f-f6bf-4c82-897d-bc409cfb4359	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	2026-08-28 10:07:09.418727+05:30	\N
5c17dcf6-e184-4884-b863-384e3fd8d713	5962899f-f6bf-4c82-897d-bc409cfb4359	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/151.0.0.0 Safari/537.36	2026-08-28 10:10:35.919414+05:30	\N
ee88cc9b-0240-431a-8ad4-69716addfc1e	a8d0e6ce-3f30-4d63-ac79-26073832e94e	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	2026-11-17 12:21:05.470788+05:30	\N
c2da99ec-e732-4bed-923d-195ecc828121	f7435b23-770c-4444-8b90-eee5ff4645bf	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	2026-11-17 12:21:51.028286+05:30	\N
66d5bd65-135c-4289-bc06-855e70dfdd33	f7435b23-770c-4444-8b90-eee5ff4645bf	\N	\N	2026-11-17 14:02:17.405825+05:30	\N
edb58bff-70ca-4389-b72c-c95592dddf1a	f7435b23-770c-4444-8b90-eee5ff4645bf	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	2026-11-17 14:02:21.988365+05:30	\N
5c74a00f-c073-4367-873a-5a86f2c3804d	f7435b23-770c-4444-8b90-eee5ff4645bf	\N	\N	2026-11-17 15:14:42.797411+05:30	\N
66133458-b25e-49f1-adfc-a06e73e19746	f7435b23-770c-4444-8b90-eee5ff4645bf	\N	\N	2026-11-17 15:14:42.804834+05:30	\N
52f78151-f037-4334-a6ac-553e6c55adf5	f7435b23-770c-4444-8b90-eee5ff4645bf	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	2026-11-17 15:21:29.089684+05:30	\N
f2a3fce9-667e-494d-b25f-fdb7120a19f5	e89a37ab-5397-4c64-ab5e-82da72c25325	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	2026-11-17 15:22:12.488362+05:30	\N
057ed98f-48f9-4b42-bc5a-b76f0e62386c	f7435b23-770c-4444-8b90-eee5ff4645bf	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	2026-11-17 15:22:25.329235+05:30	\N
138110d4-3561-45e4-b845-156cb9180fba	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	2026-11-17 15:23:30.551957+05:30	\N
63eaf8ea-30c5-494d-aab0-5ec71df8ad79	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	\N	\N	2026-11-17 16:26:38.698557+05:30	\N
5fd8b959-8aee-41d7-a613-6bd19ade8468	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	2026-11-17 16:28:37.482782+05:30	\N
28c0886c-cf7f-4181-8410-b03aa357e266	1441fd94-953f-4c4e-8abf-ed87602868c3	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	2026-11-17 16:48:17.483826+05:30	\N
bf99a979-0573-4555-8585-de912434b50e	bc5f86c0-5a6f-4193-9e52-befc3fea8828	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	2026-11-17 16:49:55.978108+05:30	\N
769ec2b8-20f4-4ed1-a9a2-dd74305ef9fc	1441fd94-953f-4c4e-8abf-ed87602868c3	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	2026-11-17 17:19:34.026448+05:30	\N
2e0040ab-4f5c-49a1-8443-506cd0c03e44	1441fd94-953f-4c4e-8abf-ed87602868c3	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	2026-11-17 16:51:24.768982+05:30	\N
0a2c2c25-3f9c-4059-bd04-871505ba41cb	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	2026-11-17 17:45:42.045899+05:30	\N
1101d316-502c-4d52-8549-f1a3fbe9036d	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	2026-11-17 17:45:44.498564+05:30	\N
22aade04-7b9e-4dfb-9678-124693e76f26	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	2026-11-17 17:45:51.438869+05:30	\N
51e7408c-1af6-45da-83b9-1959cfca6bf8	1441fd94-953f-4c4e-8abf-ed87602868c3	\N	\N	2026-11-18 08:41:17.223563+05:30	\N
755777bc-9eb3-4eac-9f39-1b6b94cf4ba9	1441fd94-953f-4c4e-8abf-ed87602868c3	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	2026-11-18 08:41:22.064431+05:30	\N
d9ac1101-880f-49c0-b929-ba02f85a2226	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	2026-11-18 08:49:11.199994+05:30	\N
fc736ade-10d0-4ea6-8997-d2ac17b7e90f	1441fd94-953f-4c4e-8abf-ed87602868c3	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	2026-11-18 09:45:34.195904+05:30	\N
ec12f02d-7f8f-4760-bba2-49422577d582	1441fd94-953f-4c4e-8abf-ed87602868c3	\N	\N	2026-11-18 11:38:12.133845+05:30	\N
c8cc426c-8a8b-49dc-8aad-0502ae2bef96	1441fd94-953f-4c4e-8abf-ed87602868c3	\N	\N	2026-11-18 11:38:12.140901+05:30	\N
74aae92b-4f71-4dc4-a901-521f2342bfaa	1441fd94-953f-4c4e-8abf-ed87602868c3	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	2026-11-18 11:38:18.873086+05:30	\N
e77b403c-e0b5-4018-b464-5defbf9a5321	1441fd94-953f-4c4e-8abf-ed87602868c3	\N	\N	2026-11-18 15:48:20.689021+05:30	\N
ca170d6d-7cc4-429a-a6ba-a7ae76f3ecfe	1441fd94-953f-4c4e-8abf-ed87602868c3	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	2026-11-18 15:48:23.943266+05:30	\N
040e52d7-4867-4a32-830c-d22aae48cc40	1441fd94-953f-4c4e-8abf-ed87602868c3	\N	\N	2026-11-18 17:17:48.884982+05:30	\N
b318bb28-1be8-471d-862f-dc985001bef2	1441fd94-953f-4c4e-8abf-ed87602868c3	\N	\N	2026-11-19 08:30:05.11725+05:30	\N
27b29866-d84d-4f48-9895-4b6457546879	1441fd94-953f-4c4e-8abf-ed87602868c3	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	2026-11-19 08:48:27.04924+05:30	\N
563c9744-01b1-42ce-adfd-ba34513dc8e0	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	2026-11-19 09:08:14.582838+05:30	\N
f6981d17-9614-46af-87b6-e959a920b588	1441fd94-953f-4c4e-8abf-ed87602868c3	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	2026-11-19 11:03:58.29449+05:30	\N
c633c1a8-e5e5-449e-bab6-b9ae6af29286	1441fd94-953f-4c4e-8abf-ed87602868c3	\N	\N	2026-11-19 12:06:31.917018+05:30	\N
3e71d0cc-f42a-4b2d-9cda-90d104bf9a7c	1441fd94-953f-4c4e-8abf-ed87602868c3	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	2026-11-19 12:06:36.431588+05:30	\N
f8cd1759-074a-4c89-8614-0c915a50a313	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	2026-11-19 12:49:29.068925+05:30	\N
79e20279-9ab8-403b-8764-5b197bea5f7d	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	\N	\N	2026-11-19 13:51:56.783344+05:30	\N
81f7a4e3-8b8f-4c60-82ed-fcf146658ce0	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	\N	\N	2026-11-19 13:51:56.80573+05:30	\N
2d2ac91b-0a9f-41c1-99df-c7acd6b9eeb0	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	\N	\N	2026-11-19 13:51:56.817535+05:30	\N
bbe4069e-a830-4031-8c99-8cc5e00267f7	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	2026-11-19 13:52:02.251831+05:30	\N
5498430f-f35d-4861-9f06-9afc7e235ec1	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	2026-11-19 14:45:14.273373+05:30	\N
e21b02bd-3653-42e9-b9d3-99539980e11d	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	\N	\N	2026-11-19 16:21:46.165569+05:30	\N
57d3018e-06f5-44a3-9915-64ebb3988f0e	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	2026-11-19 16:21:49.95814+05:30	\N
20623c08-67b6-4451-ad24-f821a7322f1c	1441fd94-953f-4c4e-8abf-ed87602868c3	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	2026-11-19 16:22:53.803889+05:30	\N
d7492df4-b3b7-41c3-8a11-1f0c7540cef6	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	2026-11-24 16:39:49.402265+05:30	\N
7854751c-c012-4638-831c-8e411de3e865	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	\N	\N	2026-11-24 17:40:02.359252+05:30	\N
c6bebaab-fc3c-4549-b740-6f7d6d49bbed	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	\N	\N	2026-11-25 09:14:15.179912+05:30	\N
4b88bba3-729c-4851-80d6-50e5a0699430	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	2026-11-25 09:14:19.75318+05:30	\N
f8c5c746-14cd-439a-b156-7f6e2227e395	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	\N	\N	2026-11-25 10:37:42.852529+05:30	\N
08665f92-508a-459d-844a-1ab679858a6f	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	127.0.0.1	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	2026-11-25 10:37:46.795802+05:30	\N
9bb774c2-5289-44e3-8f26-bad661417e80	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	192.168.1.166	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36	2026-11-25 11:19:48.03998+05:30	\N
8d3eb59a-4e21-4e3a-b814-1360f17568f8	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	\N	\N	2026-11-25 11:38:23.286039+05:30	\N
aee9be9c-cb5d-4d3b-b042-90d709bc4a9b	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	\N	\N	2026-11-25 11:38:23.381391+05:30	\N
94950629-8674-4c47-a92a-bae51e1a4a24	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	192.168.1.108	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	2026-11-25 11:38:27.564815+05:30	\N
389bbf5d-3c58-4e30-94d1-f8fb8fd09697	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	192.168.1.108	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	2026-11-25 11:44:22.060076+05:30	\N
7ddca3ed-64c4-474a-815f-4106dd35b23b	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	\N	\N	2026-11-25 12:44:25.702816+05:30	\N
adcebb5c-baf5-4f5a-b087-270407fde056	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	192.168.1.108	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36	2026-11-25 12:44:29.234604+05:30	\N
8a3b93a5-6fc5-464d-8af2-dc00da416fe6	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	\N	\N	2026-11-25 14:11:03.416455+05:30	\N
8a5fab56-d7eb-4efc-9d14-a32d9e0d21b3	f5972ee8-0adf-4a16-87d9-bfe9878b2c80	192.168.1.176	Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/157.0.0.0 Safari/537.36 Edg/157.0.0.0	2026-11-25 14:50:00.802605+05:30	\N
\.


--
-- Data for Name: teams; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.teams (id, department_id, name, created_at, organization_id, policy_id) FROM stdin;
3bd211f0-b0ec-4dce-9024-abb93440133b	\N	Digital Marketing	2026-11-19 14:46:38.866649+05:30	2abb8ee0-aad5-480f-a1cc-6f05d67ca3a4	67170472-1e72-43ce-a666-e803ca6b81ef
ccd4afaa-0356-4087-b72c-32c9b21af753	\N	Development	2026-11-19 14:47:40.712549+05:30	2abb8ee0-aad5-480f-a1cc-6f05d67ca3a4	0a124ee3-fb86-4997-a6e1-64a17c0cdc69
\.


--
-- Data for Name: users; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.users (id, organization_id, team_id, email, password_hash, first_name, last_name, role, is_active, created_at, updated_at, custom_role_id) FROM stdin;
e89a37ab-5397-4c64-ab5e-82da72c25325	48faac51-30a1-4b06-ae24-a934477baeb3	\N	test@test.com	$argon2id$v=19$m=65536,t=3,p=4$4iDClxiXDhEhyqD+6mjztA$1th1Ab2bGgUVAmxgN2bfXFs2l7G7rcb55r7T3BxR6zc	test		Admin	t	2026-08-06 12:29:00.573824+05:30	2026-08-06 12:29:00.573824+05:30	\N
1f5297c9-32c2-4496-a80f-6b4cdfa76983	44ae5e4a-e0b6-44b1-8675-86519bdeb7dc	\N	test_admin@testcorp.com	$argon2id$v=19$m=65536,t=3,p=4$NXi5Cj7y4GIkK8ER95ZyoQ$WmVqw1m3tkNpyf1aXT7fS1fA3C3ob/0+AMxBnF5HTG0	Test	Admin	Admin	t	2026-08-06 13:29:00.477508+05:30	2026-08-06 13:29:00.477508+05:30	\N
a8d0e6ce-3f30-4d63-ac79-26073832e94e	48faac51-30a1-4b06-ae24-a934477baeb3	\N	sibi@seizetechnologies.com	$argon2id$v=19$m=65536,t=3,p=4$TMcwcrxYsuwwJnprTDa4DA$81wPLuDV3Mw2it+Y1+nox1jSY2BdL4PzyQjKLom956M	sibi	saran	Employee	t	2026-08-07 10:15:06.513601+05:30	2026-08-07 10:15:06.513601+05:30	a931b5fe-3de3-4e9d-a543-27fae9ae6409
67bace90-0ffc-4175-9ff9-ee52ac171afb	f7dc01af-dc0c-4b13-bb0d-6a28acef26a2	\N	dev@seize.com	$argon2id$v=19$m=65536,t=3,p=4$3ERPZ86+anTPfd848or6qw$dPmlRKGDZ3Z2paNmnKR5MxS372SrJrTpOBlAyKBzqqY	Dev	Sei	Admin	t	2026-08-12 11:54:21.618888+05:30	2026-08-12 11:54:21.618888+05:30	\N
5962899f-f6bf-4c82-897d-bc409cfb4359	2abb8ee0-aad5-480f-a1cc-6f05d67ca3a4	\N	loges@seizetechnologies.com	$argon2id$v=19$m=65536,t=3,p=4$o+JIHtVhAKZ+qgkG300hpQ$o2OBXf/9RSo81PlxpkTI23bZgmeaRVYv7qup7MkvOoU	loges	c	Admin	t	2026-08-06 12:27:39.363356+05:30	2026-08-06 12:27:39.363356+05:30	\N
71391154-af2e-4f37-9b7e-2d6374ebae17	56040294-4997-4497-9ce6-1db7a2af1e5c	\N	superadmin@seize.local	$argon2id$v=19$m=65536,t=3,p=4$7NXfugx8AiD2FYrLd5CY1g$9zbsJmJSzx4Kjt+CSPw4boCY3LcrA6awRiQ2ZVbiPcg	Super	Admin	SuperAdmin	t	2026-08-18 12:00:58.667501+05:30	2026-08-18 12:00:58.667501+05:30	\N
f5972ee8-0adf-4a16-87d9-bfe9878b2c80	2abb8ee0-aad5-480f-a1cc-6f05d67ca3a4	\N	training1@amvionlabs.com	$argon2id$v=19$m=65536,t=3,p=4$b9N4rCAiiEniczmG9QYwcQ$1ajPLpjGpLagjCynf4b7SecdcXZUOAzlGDs7vlCreUM	Ricky		SuperAdmin	t	2026-11-17 15:23:13.77594+05:30	2026-11-17 15:23:13.77594+05:30	\N
1441fd94-953f-4c4e-8abf-ed87602868c3	2abb8ee0-aad5-480f-a1cc-6f05d67ca3a4	\N	webdeveloper1@amvionlabs.com	$argon2id$v=19$m=65536,t=3,p=4$rnz7iW+HOAAI3b6imSFAcw$elE3oJE+yRAS8RhXBz1MccDSr2p2ksNqMhbyWwFntH4	Naveed		Admin	t	2026-11-17 16:48:09.518518+05:30	2026-11-17 16:48:09.518518+05:30	\N
bc5f86c0-5a6f-4193-9e52-befc3fea8828	2abb8ee0-aad5-480f-a1cc-6f05d67ca3a4	\N	santhosh@observelite.com	$argon2id$v=19$m=65536,t=3,p=4$shLS8tdCKS9OWBRezItMfg$9lHHchuRPm7IqTDYjQnrlP+pA/C08hIG1dQLJwB5gLI	santhosh		Employee	t	2026-11-17 16:49:47.876816+05:30	2026-11-17 16:49:47.876816+05:30	\N
f7435b23-770c-4444-8b90-eee5ff4645bf	48faac51-30a1-4b06-ae24-a934477baeb3	\N	admin@acme.com	$argon2id$v=19$m=65536,t=3,p=4$nb893Q2nY8KXD9TjPLjCgA$wE42LXs2noS0KsGnHwx8W0ZtMOEngrlPF7gi6f6kQXQ	Admin	User	SuperAdmin	t	2026-07-30 11:04:01.626961+05:30	2026-11-19 14:47:22.986493+05:30	\N
\.


--
-- Name: application_logs_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.application_logs_id_seq', 1186, true);


--
-- Name: audit_logs_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.audit_logs_id_seq', 61, true);


--
-- Name: browser_logs_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.browser_logs_id_seq', 1, false);


--
-- Name: heartbeats_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.heartbeats_id_seq', 896, true);


--
-- Name: idle_logs_id_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.idle_logs_id_seq', 33, true);


--
-- Name: alembic_version alembic_version_pkc; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.alembic_version
    ADD CONSTRAINT alembic_version_pkc PRIMARY KEY (version_num);


--
-- Name: alerts alerts_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.alerts
    ADD CONSTRAINT alerts_pkey PRIMARY KEY (id);


--
-- Name: application_logs application_logs_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.application_logs
    ADD CONSTRAINT application_logs_pkey PRIMARY KEY (id);


--
-- Name: audit_logs audit_logs_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.audit_logs
    ADD CONSTRAINT audit_logs_pkey PRIMARY KEY (id);


--
-- Name: browser_logs browser_logs_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.browser_logs
    ADD CONSTRAINT browser_logs_pkey PRIMARY KEY (id);


--
-- Name: custom_roles custom_roles_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.custom_roles
    ADD CONSTRAINT custom_roles_pkey PRIMARY KEY (id);


--
-- Name: departments departments_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.departments
    ADD CONSTRAINT departments_pkey PRIMARY KEY (id);


--
-- Name: device_status device_status_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.device_status
    ADD CONSTRAINT device_status_pkey PRIMARY KEY (device_id);


--
-- Name: devices devices_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.devices
    ADD CONSTRAINT devices_pkey PRIMARY KEY (id);


--
-- Name: heartbeats heartbeats_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.heartbeats
    ADD CONSTRAINT heartbeats_pkey PRIMARY KEY (id);


--
-- Name: idle_logs idle_logs_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.idle_logs
    ADD CONSTRAINT idle_logs_pkey PRIMARY KEY (id);


--
-- Name: organizations organizations_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.organizations
    ADD CONSTRAINT organizations_pkey PRIMARY KEY (id);


--
-- Name: policies policies_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.policies
    ADD CONSTRAINT policies_pkey PRIMARY KEY (id);


--
-- Name: refresh_tokens refresh_tokens_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.refresh_tokens
    ADD CONSTRAINT refresh_tokens_pkey PRIMARY KEY (id);


--
-- Name: report_exports report_exports_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.report_exports
    ADD CONSTRAINT report_exports_pkey PRIMARY KEY (id);


--
-- Name: screenshots screenshots_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.screenshots
    ADD CONSTRAINT screenshots_pkey PRIMARY KEY (id);


--
-- Name: sessions sessions_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sessions
    ADD CONSTRAINT sessions_pkey PRIMARY KEY (id);


--
-- Name: teams teams_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.teams
    ADD CONSTRAINT teams_pkey PRIMARY KEY (id);


--
-- Name: users users_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_pkey PRIMARY KEY (id);


--
-- Name: ix_alerts_device_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX ix_alerts_device_id ON public.alerts USING btree (device_id);


--
-- Name: ix_application_logs_app_name; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX ix_application_logs_app_name ON public.application_logs USING btree (app_name);


--
-- Name: ix_application_logs_device_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX ix_application_logs_device_id ON public.application_logs USING btree (device_id);


--
-- Name: ix_application_logs_start_time; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX ix_application_logs_start_time ON public.application_logs USING btree (start_time);


--
-- Name: ix_audit_logs_user_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX ix_audit_logs_user_id ON public.audit_logs USING btree (user_id);


--
-- Name: ix_browser_logs_device_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX ix_browser_logs_device_id ON public.browser_logs USING btree (device_id);


--
-- Name: ix_browser_logs_domain; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX ix_browser_logs_domain ON public.browser_logs USING btree (domain);


--
-- Name: ix_browser_logs_start_time; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX ix_browser_logs_start_time ON public.browser_logs USING btree (start_time);


--
-- Name: ix_custom_roles_organization_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX ix_custom_roles_organization_id ON public.custom_roles USING btree (organization_id);


--
-- Name: ix_heartbeats_device_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX ix_heartbeats_device_id ON public.heartbeats USING btree (device_id);


--
-- Name: ix_idle_logs_device_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX ix_idle_logs_device_id ON public.idle_logs USING btree (device_id);


--
-- Name: ix_idle_logs_start_time; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX ix_idle_logs_start_time ON public.idle_logs USING btree (start_time);


--
-- Name: ix_refresh_tokens_token; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX ix_refresh_tokens_token ON public.refresh_tokens USING btree (token);


--
-- Name: ix_screenshots_captured_at; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX ix_screenshots_captured_at ON public.screenshots USING btree (captured_at);


--
-- Name: ix_screenshots_device_id; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX ix_screenshots_device_id ON public.screenshots USING btree (device_id);


--
-- Name: ix_users_email; Type: INDEX; Schema: public; Owner: postgres
--

CREATE UNIQUE INDEX ix_users_email ON public.users USING btree (email);


--
-- Name: alerts alerts_device_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.alerts
    ADD CONSTRAINT alerts_device_id_fkey FOREIGN KEY (device_id) REFERENCES public.devices(id) ON DELETE CASCADE;


--
-- Name: application_logs application_logs_device_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.application_logs
    ADD CONSTRAINT application_logs_device_id_fkey FOREIGN KEY (device_id) REFERENCES public.devices(id) ON DELETE CASCADE;


--
-- Name: audit_logs audit_logs_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.audit_logs
    ADD CONSTRAINT audit_logs_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE SET NULL;


--
-- Name: browser_logs browser_logs_device_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.browser_logs
    ADD CONSTRAINT browser_logs_device_id_fkey FOREIGN KEY (device_id) REFERENCES public.devices(id) ON DELETE CASCADE;


--
-- Name: custom_roles custom_roles_organization_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.custom_roles
    ADD CONSTRAINT custom_roles_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES public.organizations(id) ON DELETE CASCADE;


--
-- Name: departments departments_organization_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.departments
    ADD CONSTRAINT departments_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES public.organizations(id) ON DELETE CASCADE;


--
-- Name: device_status device_status_device_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.device_status
    ADD CONSTRAINT device_status_device_id_fkey FOREIGN KEY (device_id) REFERENCES public.devices(id) ON DELETE CASCADE;


--
-- Name: devices devices_organization_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.devices
    ADD CONSTRAINT devices_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES public.organizations(id) ON DELETE CASCADE;


--
-- Name: devices devices_policy_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.devices
    ADD CONSTRAINT devices_policy_id_fkey FOREIGN KEY (policy_id) REFERENCES public.policies(id) ON DELETE SET NULL;


--
-- Name: devices devices_team_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.devices
    ADD CONSTRAINT devices_team_id_fkey FOREIGN KEY (team_id) REFERENCES public.teams(id) ON DELETE SET NULL;


--
-- Name: heartbeats heartbeats_device_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.heartbeats
    ADD CONSTRAINT heartbeats_device_id_fkey FOREIGN KEY (device_id) REFERENCES public.devices(id) ON DELETE CASCADE;


--
-- Name: idle_logs idle_logs_device_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.idle_logs
    ADD CONSTRAINT idle_logs_device_id_fkey FOREIGN KEY (device_id) REFERENCES public.devices(id) ON DELETE CASCADE;


--
-- Name: policies policies_organization_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.policies
    ADD CONSTRAINT policies_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES public.organizations(id) ON DELETE CASCADE;


--
-- Name: refresh_tokens refresh_tokens_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.refresh_tokens
    ADD CONSTRAINT refresh_tokens_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: report_exports report_exports_organization_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.report_exports
    ADD CONSTRAINT report_exports_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES public.organizations(id) ON DELETE CASCADE;


--
-- Name: report_exports report_exports_requested_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.report_exports
    ADD CONSTRAINT report_exports_requested_by_fkey FOREIGN KEY (requested_by) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: screenshots screenshots_device_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.screenshots
    ADD CONSTRAINT screenshots_device_id_fkey FOREIGN KEY (device_id) REFERENCES public.devices(id) ON DELETE CASCADE;


--
-- Name: sessions sessions_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.sessions
    ADD CONSTRAINT sessions_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- Name: teams teams_department_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.teams
    ADD CONSTRAINT teams_department_id_fkey FOREIGN KEY (department_id) REFERENCES public.departments(id) ON DELETE CASCADE;


--
-- Name: teams teams_organization_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.teams
    ADD CONSTRAINT teams_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES public.organizations(id) ON DELETE CASCADE;


--
-- Name: teams teams_policy_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.teams
    ADD CONSTRAINT teams_policy_id_fkey FOREIGN KEY (policy_id) REFERENCES public.policies(id) ON DELETE SET NULL;


--
-- Name: users users_custom_role_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_custom_role_id_fkey FOREIGN KEY (custom_role_id) REFERENCES public.custom_roles(id) ON DELETE SET NULL;


--
-- Name: users users_organization_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES public.organizations(id) ON DELETE CASCADE;


--
-- Name: users users_team_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_team_id_fkey FOREIGN KEY (team_id) REFERENCES public.teams(id) ON DELETE SET NULL;


--
-- PostgreSQL database dump complete
--

\unrestrict AGAmBgo2avyT6m4rHhcbLzuikdrCYQULKrZJBX6bAfa2iRggCArnq3yqyfnNqaT

