# DNS records that are not directly connected to LXC or a Proxmox VM.

# ====== Proxmox 1 ======

resource "cloudflare_dns_record" "proxmox-1_dot_mgmt_dot_home" {
  zone_id = var.zone_id_1
  name    = "proxmox-1.mgmt.home"
  content = "10.20.0.50"
  type    = "A"
  ttl     = 1
  proxied = false
  comment = "tofu;home-lab;proxmox"
}

# ====== TrueNAS Containers ======

resource "cloudflare_dns_record" "proxmox-backup-server_dot_mgmt_dot_home" {
  zone_id = var.zone_id_1
  name    = "proxmox-backup-server.mgmt.home"
  content = "10.20.1.103"
  type    = "A"
  ttl     = 1
  proxied = false
  comment = "tofu;home-lab;TrueNAS"
}

resource "cloudflare_dns_record" "s3-storage_dot_mgmt_dot_home" {
  zone_id = var.zone_id_1
  name    = "s3-storage.mgmt.home"
  content = "10.20.1.148"
  type    = "A"
  ttl     = 1
  proxied = false
  comment = "tofu;home-lab;TrueNAS"
}

resource "cloudflare_dns_record" "s3-storage_dot_data_dot_home" {
  zone_id = var.zone_id_1
  name    = "s3-storage.data.home"
  content = "10.30.1.128"
  type    = "A"
  ttl     = 1
  proxied = false
  comment = "tofu;home-lab;TrueNAS"
}

resource "cloudflare_dns_record" "borg_dot_data_dot_home" {
  zone_id = var.zone_id_1
  name    = "borg.data.home"
  content = "10.30.1.128"
  type    = "A"
  ttl     = 1
  proxied = false
  comment = "tofu;home-lab;TrueNAS"
}

# ====== TrueNAS Hosts ======

resource "cloudflare_dns_record" "truenas_dot_data_dot_home" {
  zone_id = var.zone_id_1
  name    = "truenas.data.home"
  content = "10.30.0.50"
  type    = "A"
  ttl     = 1
  proxied = false
  comment = "tofu;home-lab;TrueNAS"
}

resource "cloudflare_dns_record" "truenas_dot_mgmt_dot_home" {
  zone_id = var.zone_id_1
  name    = "truenas.mgmt.home"
  content = "10.20.0.52"
  type    = "A"
  ttl     = 1
  proxied = false
  comment = "tofu;home-lab;TrueNAS"
}

resource "cloudflare_dns_record" "truenas-old_dot_mgmt_dot_home" {
  zone_id = var.zone_id_1
  name    = "truenas-old.mgmt.home"
  content = "10.20.0.51"
  type    = "A"
  ttl     = 1
  proxied = false
  comment = "tofu;home-lab;TrueNAS"
}

# ====== Kubernetes ======

resource "cloudflare_dns_record" "k8s-prod-1_dot_home" {
  zone_id = var.zone_id_1
  name    = "k8s-prod-1.home"
  content = "10.50.0.10" # virtual ip address for the control plane (kube-vip load balancer)
  type    = "A"
  ttl     = 1
  proxied = false
  comment = "tofu;home-lab;K8s"
}

resource "cloudflare_dns_record" "wildcard_dot_k8s-prod-1_dot_home" {
  zone_id = var.zone_id_1
  name    = "*.k8s-prod-1.home"
  content = "10.50.2.100" # ip address of the traefik service load balancer
  type    = "A"
  ttl     = 1
  proxied = false
  comment = "tofu;home-lab;K8s;traefik"
}

# ====== Aliases ======

resource "cloudflare_dns_record" "auth_dot_home" {
  zone_id = var.zone_id_1
  name    = "auth.home"
  content = "authentik.debian-02.prod.home.sauers.link"
  type    = "CNAME"
  ttl     = 1
  proxied = false
  comment = "tofu;home-lab;authentik"
}

resource "cloudflare_dns_record" "docs_dot_home" {
  zone_id = var.zone_id_1
  name    = "docs.home"
  content = "paperless-ngx.debian-02.prod.home.sauers.link"
  type    = "CNAME"
  ttl     = 1
  proxied = false
  comment = "tofu;home-lab;paperless-ngx"
}

resource "cloudflare_dns_record" "mlops_dot_home" {
  zone_id = var.zone_id_1
  name    = "mlops.home"
  content = "mlflow.debian-02.prod.home.sauers.link"
  type    = "CNAME"
  ttl     = 1
  proxied = false
  comment = "tofu;home-lab;mlflow"
}

resource "cloudflare_dns_record" "streaming_dot_home" {
  zone_id = var.zone_id_1
  name    = "streaming.home"
  content = "streaming.debian-01.prod.home.sauers.link"
  type    = "CNAME"
  ttl     = 1
  proxied = false
  comment = "tofu;home-lab;paperless-ngx"
}

resource "cloudflare_dns_record" "ical_dot_home" {
  zone_id = var.zone_id_1
  name    = "ical.home"
  content = "debian-02.prod.home.sauers.link"
  type    = "CNAME"
  ttl     = 1
  proxied = false
  comment = "tofu;home-lab;ical-reverse-proxy"
}

# ====== Applications ======

resource "cloudflare_dns_record" "router_dot_mgmt_dot_home" {
  zone_id = var.zone_id_1
  name    = "router.mgmt.home"
  content = "10.20.0.1"
  type    = "A"
  ttl     = 1
  proxied = false
  comment = "tofu;home-lab;router"
}

resource "cloudflare_dns_record" "cloud_dot_home" {
  zone_id = var.zone_id_1
  name    = "cloud.home"
  content = "10.50.0.12"
  type    = "A"
  ttl     = 1
  proxied = false
  comment = "tofu;home-lab;nextcloud"
}

resource "cloudflare_dns_record" "agent_dot_home" {
  zone_id = var.zone_id_1
  name    = "agent.home"
  content = "10.50.0.11"
  type    = "A"
  ttl     = 1
  proxied = false
  comment = "tofu;home-lab;nextcloud"
}

# ====== unmanaged VMs ======

resource "cloudflare_dns_record" "win11_dot_mgmt_dot_home" {
  zone_id = var.zone_id_1
  name    = "win11.mgmt.home"
  content = "10.20.1.189"
  type    = "A"
  ttl     = 1
  proxied = false
  comment = "tofu;home-lab;win11"
}
