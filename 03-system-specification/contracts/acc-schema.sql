-- BANK-01-DOB / ACC / R1 v0.2. Reference DDL for a fresh PostgreSQL sandbox.

-- No production data, privileges, retention jobs or triggers. Cross-table decisions belong to the service.

BEGIN;

CREATE TABLE app (
    app_id VARCHAR(36) NOT NULL PRIMARY KEY,
    submission_ref VARCHAR(64) NOT NULL,
    version INTEGER NOT NULL,
    subject_id VARCHAR(64) NOT NULL,
    product VARCHAR(24) NOT NULL,
    state VARCHAR(2) NOT NULL,
    rev INTEGER NOT NULL,
    cif_id VARCHAR(32),
    reason VARCHAR(32),
    hold BOOLEAN NOT NULL,
    received_at TIMESTAMPTZ NOT NULL,
    updated_at TIMESTAMPTZ NOT NULL,
    CHECK (version > 0 AND rev > 0),
    CHECK (state IN ('S0','S1','S2','S3','S4','S5','S6','S7')),
    CHECK (state NOT IN ('S3','S5') OR cif_id IS NOT NULL),
    CHECK (product='CASA-VND')
);

CREATE UNIQUE INDEX ux_active ON app(subject_id,product) WHERE state NOT IN ('S5','S7');

CREATE TABLE gate (
    gate_id VARCHAR(36) NOT NULL PRIMARY KEY,
    app_id VARCHAR(36) NOT NULL,
    version INTEGER NOT NULL,
    recipient_ref VARCHAR(64) NOT NULL,
    proof_ref VARCHAR(64) NOT NULL,
    decision VARCHAR(12) NOT NULL,
    review_ref VARCHAR(64),
    checked_at TIMESTAMPTZ NOT NULL,
    valid_to TIMESTAMPTZ,
    match_code VARCHAR(12),
    cif_id VARCHAR(32),
    product_state VARCHAR(12),
    check_ref VARCHAR(64),
    FOREIGN KEY(app_id) REFERENCES app(app_id),
    UNIQUE(app_id,gate_id),
    CHECK (decision IN ('PASS','REVIEW','DENY','UNKNOWN')),
    CHECK (cif_id IS NULL OR (match_code IS NOT NULL AND match_code='ONE')),
    CHECK (decision <> 'PASS' OR (valid_to IS NOT NULL AND valid_to > checked_at)),
    CHECK (version>0),
    CHECK (match_code IN ('ONE','NONE','MULTIPLE','MISMATCH')),
    CHECK (match_code IS NULL OR ((match_code='ONE')=(cif_id IS NOT NULL))),
    CHECK (product_state IN ('ABSENT','CLOSED','ACTIVE','BLOCKED','RESTRICTED','UNKNOWN'))
);

CREATE TABLE cmd (
    cmd_id VARCHAR(36) NOT NULL PRIMARY KEY,
    app_id VARCHAR(36) NOT NULL,
    gate_id VARCHAR(36) NOT NULL,
    kind VARCHAR(8) NOT NULL,
    seq INTEGER NOT NULL,
    prev_id VARCHAR(36),
    cif_id VARCHAR(32),
    status VARCHAR(12) NOT NULL,
    created_at TIMESTAMPTZ NOT NULL,
    sent_at TIMESTAMPTZ,
    unknown_at TIMESTAMPTZ,
    closed_at TIMESTAMPTZ,
    FOREIGN KEY(app_id,gate_id) REFERENCES gate(app_id,gate_id),
    UNIQUE(app_id,cmd_id),
    UNIQUE(app_id,kind,cmd_id),
    UNIQUE(app_id,kind,seq),
    FOREIGN KEY(app_id,kind,prev_id) REFERENCES cmd(app_id,kind,cmd_id),
    UNIQUE(prev_id),
    CHECK ((seq=1 AND prev_id IS NULL) OR (seq=2 AND prev_id IS NOT NULL AND prev_id<>cmd_id)),
    CHECK ((kind='OPEN' AND cif_id IS NOT NULL) OR (kind='CIF' AND cif_id IS NULL)),
    CHECK (status IN ('READY','SENT','UNKNOWN','POSTED','NO_WRITE')),
    CHECK (status<>'UNKNOWN' OR unknown_at IS NOT NULL),
    CHECK ((status IN ('POSTED','NO_WRITE')) = (closed_at IS NOT NULL)),
    CHECK (status='READY' OR sent_at IS NOT NULL),
    CHECK (unknown_at IS NULL OR (sent_at IS NOT NULL AND unknown_at>=sent_at)),
    CHECK (closed_at IS NULL OR closed_at>=sent_at)
);

CREATE UNIQUE INDEX ux_live_cmd ON cmd(app_id) WHERE status IN ('READY','SENT','UNKNOWN');

CREATE UNIQUE INDEX ux_posted ON cmd(app_id,kind) WHERE status='POSTED';

CREATE TABLE task (
    cmd_id VARCHAR(36) NOT NULL PRIMARY KEY,
    owner_id VARCHAR(64) NOT NULL,
    team VARCHAR(16) NOT NULL,
    rev INTEGER NOT NULL,
    stage VARCHAR(12) NOT NULL,
    next_at TIMESTAMPTZ,
    due_at TIMESTAMPTZ NOT NULL,
    escalated_at TIMESTAMPTZ,
    ticket VARCHAR(48),
    closed_at TIMESTAMPTZ,
    FOREIGN KEY(cmd_id) REFERENCES cmd(cmd_id),
    CHECK (rev>0 AND team IN ('KYC','CORE')),
    CHECK (stage IN ('WAIT','ESCALATED','CLOSED')),
    CHECK (stage<>'ESCALATED' OR (ticket IS NOT NULL AND escalated_at IS NOT NULL)),
    CHECK ((stage='CLOSED')=(closed_at IS NOT NULL)),
    UNIQUE(ticket),
    CHECK (stage<>'CLOSED' OR next_at IS NULL),
    CHECK ((ticket IS NULL)=(escalated_at IS NULL))
);

CREATE INDEX ix_task_due ON task(stage,next_at,due_at);

CREATE TABLE probe (
    probe_id VARCHAR(36) NOT NULL PRIMARY KEY,
    cmd_id VARCHAR(36) NOT NULL,
    trigger_by VARCHAR(12) NOT NULL,
    actor_id VARCHAR(64) NOT NULL,
    reason VARCHAR(32) NOT NULL,
    started_at TIMESTAMPTZ NOT NULL,
    lease_to TIMESTAMPTZ NOT NULL,
    ended_at TIMESTAMPTZ,
    result VARCHAR(16) NOT NULL,
    FOREIGN KEY(cmd_id) REFERENCES task(cmd_id),
    UNIQUE(cmd_id,probe_id),
    CHECK (trigger_by IN ('MANUAL','TIMER','RECOVERY')),
    CHECK (result IN ('RUNNING','POSTED','NO_WRITE','PENDING','NOT_FOUND','TIMEOUT','CONFLICT','ERROR','EXPIRED')),
    CHECK ((result='RUNNING')=(ended_at IS NULL)),
    CHECK (lease_to > started_at),
    CHECK (ended_at IS NULL OR ended_at>=started_at),
    CHECK (reason IN ('FOLLOW_UP','RECOVERY','SLA','CONFLICT','CUSTOMER_QUERY'))
);

CREATE UNIQUE INDEX ux_probe ON probe(cmd_id) WHERE result='RUNNING';

CREATE TABLE evidence (
    event_id VARCHAR(48) NOT NULL PRIMARY KEY,
    cmd_id VARCHAR(36) NOT NULL,
    probe_id VARCHAR(36),
    source VARCHAR(12) NOT NULL,
    outcome VARCHAR(16) NOT NULL,
    reason VARCHAR(32),
    proof_ref VARCHAR(64),
    no_late BOOLEAN,
    cif_id VARCHAR(32),
    digest VARCHAR(64) NOT NULL,
    observed_at TIMESTAMPTZ NOT NULL,
    received_at TIMESTAMPTZ NOT NULL,
    verdict VARCHAR(12) NOT NULL,
    FOREIGN KEY(cmd_id) REFERENCES cmd(cmd_id),
    FOREIGN KEY(cmd_id,probe_id) REFERENCES probe(cmd_id,probe_id),
    UNIQUE(cmd_id,event_id),
    CHECK (outcome IN ('POSTED','NO_WRITE','PENDING','NOT_FOUND')),
    CHECK (verdict IN ('APPLIED','WAIT','IGNORED','ISOLATED')),
    CHECK (verdict<>'APPLIED' OR (proof_ref IS NOT NULL AND ((outcome='POSTED' AND cif_id IS NOT NULL) OR (outcome='NO_WRITE' AND no_late IS TRUE AND reason IS NOT NULL)))),
    CHECK (source IN ('DIRECT','QUERY','CALLBACK')),
    CHECK ((source='QUERY')=(probe_id IS NOT NULL)),
    CHECK (verdict<>'APPLIED' OR outcome<>'NO_WRITE' OR reason IN ('TEMPORARY','DUPLICATE','POLICY','INVALID'))
);

CREATE UNIQUE INDEX ux_applied ON evidence(cmd_id) WHERE verdict='APPLIED';

CREATE TABLE acct (
    app_id VARCHAR(36) NOT NULL PRIMARY KEY,
    cmd_id VARCHAR(36) NOT NULL,
    event_id VARCHAR(48) NOT NULL,
    account_id VARCHAR(36) NOT NULL,
    number_ref VARCHAR(64) NOT NULL,
    account_name VARCHAR(120) NOT NULL,
    currency VARCHAR(3) NOT NULL,
    daily_limit NUMERIC(18,0) NOT NULL,
    effective_on DATE NOT NULL,
    opened_at TIMESTAMPTZ NOT NULL,
    FOREIGN KEY(app_id,cmd_id) REFERENCES cmd(app_id,cmd_id),
    FOREIGN KEY(cmd_id,event_id) REFERENCES evidence(cmd_id,event_id),
    UNIQUE(cmd_id),
    UNIQUE(event_id),
    UNIQUE(account_id),
    CHECK (currency='VND' AND daily_limit>=0)
);

CREATE TABLE notice (
    notice_id VARCHAR(36) NOT NULL PRIMARY KEY,
    app_id VARCHAR(36) NOT NULL,
    rev INTEGER NOT NULL,
    template VARCHAR(16) NOT NULL,
    recipient_ref VARCHAR(64) NOT NULL,
    status VARCHAR(12) NOT NULL,
    attempts INTEGER NOT NULL,
    next_at TIMESTAMPTZ,
    last_code VARCHAR(32),
    created_at TIMESTAMPTZ NOT NULL,
    FOREIGN KEY(app_id) REFERENCES app(app_id),
    UNIQUE(app_id,rev,template),
    CHECK (template IN ('OPENED','STOPPED','REVIEW')),
    CHECK (status IN ('NEW','RETRY','ACCEPTED','SUPPRESSED','DEAD')),
    CHECK (attempts>=0),
    CHECK (rev>0 AND attempts<=3)
);

CREATE INDEX ix_notice ON notice(status,next_at);

CREATE TABLE receipt (
    receipt_id VARCHAR(36) NOT NULL PRIMARY KEY,
    caller_id VARCHAR(64) NOT NULL,
    operation VARCHAR(4) NOT NULL,
    idem_key VARCHAR(64) NOT NULL,
    digest VARCHAR(64) NOT NULL,
    app_id VARCHAR(36) NOT NULL,
    resource_id VARCHAR(48) NOT NULL,
    created_at TIMESTAMPTZ NOT NULL,
    FOREIGN KEY(app_id) REFERENCES app(app_id),
    UNIQUE(caller_id,operation,idem_key),
    CHECK (operation IN ('A01','A09','A10','A13'))
);

CREATE TABLE audit (
    audit_id VARCHAR(36) NOT NULL PRIMARY KEY,
    app_id VARCHAR(36),
    version INTEGER,
    cmd_id VARCHAR(36),
    trace_id VARCHAR(48) NOT NULL,
    actor_id VARCHAR(64) NOT NULL,
    action VARCHAR(32) NOT NULL,
    from_state VARCHAR(2),
    to_state VARCHAR(2),
    reason VARCHAR(32) NOT NULL,
    ref VARCHAR(64),
    occurred_at TIMESTAMPTZ NOT NULL,
    FOREIGN KEY(app_id) REFERENCES app(app_id),
    FOREIGN KEY(app_id,cmd_id) REFERENCES cmd(app_id,cmd_id),
    CHECK (cmd_id IS NULL OR app_id IS NOT NULL)
);

CREATE INDEX ix_audit ON audit(app_id,occurred_at);

COMMIT;
