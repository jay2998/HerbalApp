-- SafePay (card / wallet hosted checkout).
--
-- Additive only: 'safepay' is appended to the enums that name how an order
-- was paid and which account money landed in; every existing value keeps its
-- place. Each "Pay" attempt opens a new SafePay session (a tracker), so the
-- trackers are kept per payment — an older one paid late is still ours.

ALTER TABLE payments
  MODIFY method ENUM('cod', 'jazzcash', 'easypaisa', 'exchange', 'safepay') NOT NULL DEFAULT 'cod';

ALTER TABLE cash_entries
  MODIFY account ENUM('jazzcash', 'easypaisa', 'bank', 'cash', 'safepay') NOT NULL;

ALTER TABLE cod_remittances
  MODIFY account ENUM('jazzcash', 'easypaisa', 'bank', 'cash', 'safepay') NOT NULL DEFAULT 'bank';

ALTER TABLE stock_purchases
  MODIFY paid_account ENUM('jazzcash', 'easypaisa', 'bank', 'cash', 'safepay') NULL;

CREATE TABLE IF NOT EXISTS safepay_trackers (
  id BIGINT UNSIGNED PRIMARY KEY AUTO_INCREMENT,
  payment_id BIGINT UNSIGNED NOT NULL,
  tracker VARCHAR(64) NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uq_safepay_tracker (tracker),
  KEY idx_safepay_payment (payment_id, id),
  FOREIGN KEY (payment_id) REFERENCES payments(id) ON DELETE CASCADE
);
