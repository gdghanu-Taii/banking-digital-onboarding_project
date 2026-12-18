-- BankingLab | KT-01 | Dữ liệu giả lập. Chỉ dùng trên lược đồ trống sau acc-schema.sql.
-- Các mốc ghi dưới đây dựng lại dữ liệu kỳ vọng. Không gọi dịch vụ hoặc mô phỏng khóa đồng thời.
-- Chạy cả tệp trong một phiên riêng. Cuối kịch bản ROLLBACK để bỏ toàn bộ dữ liệu minh họa.
BEGIN;
-- 1. Từ bản đã nộp qua kiểm tra lần đầu và kiểm tra cuối.
INSERT INTO app (app_id, submission_ref, version, subject_id, product, state, rev, cif_id, reason, hold, received_at, updated_at)
VALUES ('HS-0007', 'SB-007', 2, 'SUB-007', 'CASA-VND', 'S0', 1, NULL, NULL, FALSE, '2026-12-17T09:00:00+07:00', '2026-12-17T09:00:00+07:00');
INSERT INTO receipt (receipt_id, caller_id, operation, idem_key, digest, app_id, resource_id, created_at)
VALUES ('RCPT-07', 'HSO-SVC', 'A01', 'REQ-007-02', '3db2b1905fb5d378e149388c39de95cf8b20f327c6df1413dbb6317445f8451e', 'HS-0007', 'HS-0007', '2026-12-17T09:00:00+07:00');
INSERT INTO audit (audit_id, app_id, version, cmd_id, trace_id, actor_id, action, from_state, to_state, reason, ref, occurred_at)
VALUES ('AU-01', 'HS-0007', 2, NULL, 'TRACE-007-1', 'HSO-SVC', 'ST-01', NULL, 'S0', 'RECEIVED', 'SB-007', '2026-12-17T09:00:00+07:00');
INSERT INTO gate (gate_id, app_id, version, recipient_ref, proof_ref, decision, review_ref, checked_at, valid_to, match_code, cif_id, product_state, check_ref)
VALUES ('GT-006', 'HS-0007', 2, 'RC-007', 'PR-007', 'PASS', NULL, '2026-12-17T09:00:01+07:00', '2026-12-17T09:00:31+07:00', 'ONE', 'CF-007', 'ABSENT', 'CK-06');
UPDATE app SET state = 'S1', rev = 2, cif_id = 'CF-007', updated_at = '2026-12-17T09:00:01+07:00' WHERE app_id='HS-0007';
INSERT INTO audit (audit_id, app_id, version, cmd_id, trace_id, actor_id, action, from_state, to_state, reason, ref, occurred_at)
VALUES ('AU-02', 'HS-0007', 2, NULL, 'TRACE-007-2', 'ACC-SVC', 'ST-03', 'S0', 'S1', 'ELIGIBLE', 'GT-006', '2026-12-17T09:00:01+07:00');
INSERT INTO gate (gate_id, app_id, version, recipient_ref, proof_ref, decision, review_ref, checked_at, valid_to, match_code, cif_id, product_state, check_ref)
VALUES ('GT-007', 'HS-0007', 2, 'RC-007', 'PR-007', 'PASS', NULL, '2026-12-17T09:01:40+07:00', '2026-12-17T09:02:10+07:00', 'ONE', 'CF-007', 'ABSENT', 'CK-07');
INSERT INTO cmd (cmd_id, app_id, gate_id, kind, seq, prev_id, cif_id, status, created_at, sent_at, unknown_at, closed_at)
VALUES ('MO-007', 'HS-0007', 'GT-007', 'OPEN', 1, NULL, 'CF-007', 'READY', '2026-12-17T09:01:49+07:00', NULL, NULL, NULL);
UPDATE app SET state = 'S3', rev = 3, updated_at = '2026-12-17T09:01:49+07:00' WHERE app_id='HS-0007';
INSERT INTO audit (audit_id, app_id, version, cmd_id, trace_id, actor_id, action, from_state, to_state, reason, ref, occurred_at)
VALUES ('AU-03', 'HS-0007', 2, 'MO-007', 'TRACE-007-3', 'ACC-SVC', 'ST-09', 'S1', 'S3', 'OPEN_READY', 'GT-007', '2026-12-17T09:01:49+07:00');
UPDATE cmd SET status = 'SENT', sent_at = '2026-12-17T09:01:50+07:00' WHERE cmd_id='MO-007';
UPDATE app SET rev = 4, updated_at = '2026-12-17T09:01:50+07:00' WHERE app_id='HS-0007';
INSERT INTO audit (audit_id, app_id, version, cmd_id, trace_id, actor_id, action, from_state, to_state, reason, ref, occurred_at)
VALUES ('AU-04', 'HS-0007', 2, 'MO-007', 'TRACE-007-4', 'ACC-SVC', 'SEND', 'S3', 'S3', 'OPEN_SENT', 'MO-007', '2026-12-17T09:01:50+07:00');
-- 2. Mất phản hồi sau khi gửi. Khách gửi lại cùng khóa chỉ đọc biên nhận.
UPDATE app SET state = 'S4', rev = 5, reason = 'LOST_REPLY', updated_at = '2026-12-17T09:02:00+07:00' WHERE app_id='HS-0007';
UPDATE cmd SET status = 'UNKNOWN', unknown_at = '2026-12-17T09:02:00+07:00' WHERE cmd_id='MO-007';
INSERT INTO task (cmd_id, owner_id, team, rev, stage, next_at, due_at, escalated_at, ticket, closed_at)
VALUES ('MO-007', 'KYC-08', 'KYC', 1, 'WAIT', '2026-12-17T09:04:00+07:00', '2026-12-17T09:17:00+07:00', NULL, NULL, NULL);
INSERT INTO audit (audit_id, app_id, version, cmd_id, trace_id, actor_id, action, from_state, to_state, reason, ref, occurred_at)
VALUES ('AU-05', 'HS-0007', 2, 'MO-007', 'TRACE-007-5', 'ACC-SVC', 'ST-11', 'S3', 'S4', 'LOST_REPLY', 'MO-007', '2026-12-17T09:02:00+07:00');
INSERT INTO audit (audit_id, app_id, version, cmd_id, trace_id, actor_id, action, from_state, to_state, reason, ref, occurred_at)
VALUES ('AU-06', 'HS-0007', 2, 'MO-007', 'TRACE-007-6', 'HSO-SVC', 'ST-19', 'S4', 'S4', 'REPLAY', 'RCPT-07', '2026-12-17T09:04:00+07:00');
INSERT INTO probe (probe_id, cmd_id, trigger_by, actor_id, reason, started_at, lease_to, ended_at, result)
VALUES ('TR-007-1', 'MO-007', 'TIMER', 'ACC-SVC', 'FOLLOW_UP', '2026-12-17T09:04:00+07:00', '2026-12-17T09:04:15+07:00', NULL, 'RUNNING');
UPDATE task SET rev = 2, next_at = NULL WHERE cmd_id='MO-007';
UPDATE probe SET result = 'NOT_FOUND', ended_at = '2026-12-17T09:04:01+07:00' WHERE probe_id='TR-007-1';
INSERT INTO evidence (event_id, cmd_id, probe_id, source, outcome, reason, proof_ref, no_late, cif_id, digest, observed_at, received_at, verdict)
VALUES ('EV-LOOK-1', 'MO-007', 'TR-007-1', 'QUERY', 'NOT_FOUND', NULL, NULL, NULL, 'CF-007', '97cba05982a895c88ad11bc80a4c3ab25b0fc7e7afd543968fdadf6eee69edd5', '2026-12-17T09:04:01+07:00', '2026-12-17T09:04:01+07:00', 'WAIT');
UPDATE task SET rev = 3, next_at = '2026-12-17T09:07:00+07:00' WHERE cmd_id='MO-007';
INSERT INTO audit (audit_id, app_id, version, cmd_id, trace_id, actor_id, action, from_state, to_state, reason, ref, occurred_at)
VALUES ('AU-07', 'HS-0007', 2, 'MO-007', 'TRACE-007-7', 'ACC-SVC', 'ST-12', 'S4', 'S4', 'NOT_FOUND', 'TR-007-1', '2026-12-17T09:04:01+07:00');
INSERT INTO probe (probe_id, cmd_id, trigger_by, actor_id, reason, started_at, lease_to, ended_at, result)
VALUES ('TR-007-2', 'MO-007', 'TIMER', 'ACC-SVC', 'FOLLOW_UP', '2026-12-17T09:07:00+07:00', '2026-12-17T09:07:15+07:00', NULL, 'RUNNING');
UPDATE task SET rev = 4, next_at = NULL WHERE cmd_id='MO-007';
UPDATE probe SET result = 'PENDING', ended_at = '2026-12-17T09:07:01+07:00' WHERE probe_id='TR-007-2';
INSERT INTO evidence (event_id, cmd_id, probe_id, source, outcome, reason, proof_ref, no_late, cif_id, digest, observed_at, received_at, verdict)
VALUES ('EV-LOOK-2', 'MO-007', 'TR-007-2', 'QUERY', 'PENDING', NULL, NULL, NULL, 'CF-007', '2c69c121844eda2c7620eeb9f98388a9d52e820a6eec2ae689861fa5a69f8824', '2026-12-17T09:07:01+07:00', '2026-12-17T09:07:01+07:00', 'WAIT');
UPDATE task SET rev = 5, next_at = '2026-12-17T09:12:00+07:00' WHERE cmd_id='MO-007';
INSERT INTO audit (audit_id, app_id, version, cmd_id, trace_id, actor_id, action, from_state, to_state, reason, ref, occurred_at)
VALUES ('AU-08', 'HS-0007', 2, 'MO-007', 'TRACE-007-8', 'ACC-SVC', 'ST-12', 'S4', 'S4', 'PENDING', 'TR-007-2', '2026-12-17T09:07:01+07:00');
INSERT INTO probe (probe_id, cmd_id, trigger_by, actor_id, reason, started_at, lease_to, ended_at, result)
VALUES ('TR-007-3', 'MO-007', 'TIMER', 'ACC-SVC', 'FOLLOW_UP', '2026-12-17T09:12:00+07:00', '2026-12-17T09:12:15+07:00', NULL, 'RUNNING');
UPDATE task SET rev = 6, next_at = NULL WHERE cmd_id='MO-007';
UPDATE probe SET result = 'PENDING', ended_at = '2026-12-17T09:12:01+07:00' WHERE probe_id='TR-007-3';
INSERT INTO evidence (event_id, cmd_id, probe_id, source, outcome, reason, proof_ref, no_late, cif_id, digest, observed_at, received_at, verdict)
VALUES ('EV-LOOK-3', 'MO-007', 'TR-007-3', 'QUERY', 'PENDING', NULL, NULL, NULL, 'CF-007', 'd6ae1636cae9131611458d8a9d24a72c22d8e8f97cf49559d5bcea722cac8725', '2026-12-17T09:12:01+07:00', '2026-12-17T09:12:01+07:00', 'WAIT');
UPDATE task SET rev = 7, next_at = '2026-12-17T09:32:00+07:00' WHERE cmd_id='MO-007';
INSERT INTO audit (audit_id, app_id, version, cmd_id, trace_id, actor_id, action, from_state, to_state, reason, ref, occurred_at)
VALUES ('AU-09', 'HS-0007', 2, 'MO-007', 'TRACE-007-9', 'ACC-SVC', 'ST-12', 'S4', 'S4', 'PENDING', 'TR-007-3', '2026-12-17T09:12:01+07:00');
-- Kỳ vọng A. S4, UNKNOWN, 3 lượt tra, chưa có tài khoản.
SELECT a.state,c.status,(SELECT COUNT(*) FROM probe WHERE cmd_id=c.cmd_id) AS probes,
       (SELECT COUNT(*) FROM acct WHERE app_id=a.app_id) AS accounts
FROM app a JOIN cmd c ON a.app_id=c.app_id WHERE a.app_id='HS-0007';
-- 3. Quá hạn 15 phút, nhận kết quả qua A11. Chỉ ghi 1 lần.
INSERT INTO receipt (receipt_id, caller_id, operation, idem_key, digest, app_id, resource_id, created_at)
VALUES ('RCPT-10', 'ACC-SVC', 'A10', 'REQ-10-7', '2dd0449afa4b6dfc334430bed1b08cf1019c58546c27f4372b30d76f3cb9a876', 'HS-0007', 'TK-007', '2026-12-17T09:17:00+07:00');
UPDATE task SET team = 'CORE', stage = 'ESCALATED', owner_id = 'CORE-Q', rev = 8, ticket = 'TK-007', escalated_at = '2026-12-17T09:17:00+07:00' WHERE cmd_id='MO-007';
INSERT INTO audit (audit_id, app_id, version, cmd_id, trace_id, actor_id, action, from_state, to_state, reason, ref, occurred_at)
VALUES ('AU-10', 'HS-0007', 2, 'MO-007', 'TRACE-007-10', 'ACC-SVC', 'ST-18', 'S4', 'S4', 'SLA', 'TK-007', '2026-12-17T09:17:00+07:00');
INSERT INTO evidence (event_id, cmd_id, probe_id, source, outcome, reason, proof_ref, no_late, cif_id, digest, observed_at, received_at, verdict)
VALUES ('EV-007', 'MO-007', NULL, 'CALLBACK', 'POSTED', NULL, 'PF-007', NULL, 'CF-007', '257ce8877e43b4e394a97860a0e07362c225cdf40385fddfdac04bdac74a70ad', '2026-12-17T09:01:52+07:00', '2026-12-17T09:19:00+07:00', 'APPLIED');
UPDATE cmd SET status = 'POSTED', closed_at = '2026-12-17T09:19:00+07:00' WHERE cmd_id='MO-007';
UPDATE task SET stage = 'CLOSED', rev = 9, closed_at = '2026-12-17T09:19:00+07:00', next_at = NULL WHERE cmd_id='MO-007';
INSERT INTO acct (app_id, cmd_id, event_id, account_id, number_ref, account_name, currency, daily_limit, effective_on, opened_at)
VALUES ('HS-0007', 'MO-007', 'EV-007', 'AC-007', 'VA-007', 'KHACH HANG MAU', 'VND', 5000000, '2026-12-18', '2026-12-17T09:01:52+07:00');
UPDATE app SET state = 'S5', rev = 6, reason = 'MATCHED', updated_at = '2026-12-17T09:19:00+07:00' WHERE app_id='HS-0007';
INSERT INTO notice (notice_id, app_id, rev, template, recipient_ref, status, attempts, next_at, last_code, created_at)
VALUES ('NT-007', 'HS-0007', 6, 'OPENED', 'RC-007', 'NEW', 0, '2026-12-17T09:19:00+07:00', NULL, '2026-12-17T09:19:00+07:00');
INSERT INTO audit (audit_id, app_id, version, cmd_id, trace_id, actor_id, action, from_state, to_state, reason, ref, occurred_at)
VALUES ('AU-11', 'HS-0007', 2, 'MO-007', 'TRACE-007-11', 'ACC-SVC', 'ST-14', 'S4', 'S5', 'MATCHED', 'EV-007', '2026-12-17T09:19:00+07:00');
INSERT INTO audit (audit_id, app_id, version, cmd_id, trace_id, actor_id, action, from_state, to_state, reason, ref, occurred_at)
VALUES ('AU-12', 'HS-0007', 2, 'MO-007', 'TRACE-007-12', 'ACC-SVC', 'ST-21', 'S5', 'S5', 'IGNORED', 'EV-007', '2026-12-17T09:19:05+07:00');
UPDATE notice SET status = 'RETRY', attempts = 1, next_at = '2026-12-17T09:21:00+07:00', last_code = 'UNAVAILABLE' WHERE notice_id='NT-007';
INSERT INTO audit (audit_id, app_id, version, cmd_id, trace_id, actor_id, action, from_state, to_state, reason, ref, occurred_at)
VALUES ('AU-13', 'HS-0007', 2, 'MO-007', 'TRACE-007-13', 'ACC-SVC', 'ST-20', 'S5', 'S5', 'NTF_ERROR', 'NT-007', '2026-12-17T09:20:00+07:00');
-- Kỳ vọng B. S5, POSTED, CLOSED, RETRY, 1 tài khoản, 1 sự kiện áp dụng và 1 thông báo.
SELECT a.state,c.status,t.stage,n.status AS notice_status,
       (SELECT COUNT(*) FROM acct WHERE app_id=a.app_id) AS accounts,
       (SELECT COUNT(*) FROM evidence WHERE cmd_id=c.cmd_id AND verdict='APPLIED') AS applied,
       (SELECT COUNT(*) FROM notice WHERE app_id=a.app_id) AS notices
FROM app a JOIN cmd c ON c.app_id=a.app_id JOIN task t ON t.cmd_id=c.cmd_id
JOIN notice n ON n.app_id=a.app_id WHERE a.app_id='HS-0007';
-- Kỳ vọng C. Có đủ 13 dấu vết từ ST-01 tới ST-20, trong đó có ST-21 trước ST-20.
SELECT occurred_at, action, from_state, to_state, reason, ref
FROM audit WHERE app_id='HS-0007' ORDER BY occurred_at, audit_id;
ROLLBACK;
