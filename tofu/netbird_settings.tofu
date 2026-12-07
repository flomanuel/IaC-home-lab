resource "netbird_account_settings" "settings" {
  user_approval_required     = true
  groups_propagation_enabled = true

  # Kein zeitbasierter Session-Ablauf: Die Session laeuft erst ab, wenn der
  # NetBird-Agent bzw. der Rechner neu gestartet wird.
  # Gilt nur fuer Peers mit interaktivem SSO-Login (nicht Setup-Key-Peers).
  peer_login_expiration_enabled      = false
  peer_inactivity_expiration_enabled = false
}
