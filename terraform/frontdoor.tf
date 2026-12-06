# ==============================================================================
# Azure Front Door Standard + Web Application Firewall (WAF)
# Capa de Seguridad Perimetral, Balanceo Global y Terminación TLS en el Borde
# ==============================================================================

# 1. Perfil de Azure Front Door Standard
resource "azurerm_cdn_frontdoor_profile" "afd" {
  count               = var.enable_frontdoor ? 1 : 0
  name                = "afd-${var.project_prefix}"
  resource_group_name = azurerm_resource_group.rg.name
  sku_name            = "Standard_AzureFrontDoor"
}

# 2. Endpoint de Entrada Global de Front Door
resource "azurerm_cdn_frontdoor_endpoint" "endpoint" {
  count                    = var.enable_frontdoor ? 1 : 0
  name                     = "fde-${var.project_prefix}"
  cdn_frontdoor_profile_id = azurerm_cdn_frontdoor_profile.afd[0].id
}

# 3. Grupo de Origen apuntando al App Service del Backend
resource "azurerm_cdn_frontdoor_origin_group" "og_backend" {
  count                    = var.enable_frontdoor ? 1 : 0
  name                     = "og-backend"
  cdn_frontdoor_profile_id = azurerm_cdn_frontdoor_profile.afd[0].id

  load_balancing {
    additional_latency_in_milliseconds = 50
    sample_size                        = 4
    successful_samples_required        = 3
  }

  health_probe {
    path                = "/swagger"
    protocol            = "Https"
    interval_in_seconds = 120
    request_type        = "HEAD"
  }
}

# 4. Origen individual (Linux Web App)
resource "azurerm_cdn_frontdoor_origin" "origin_backend" {
  count                          = var.enable_frontdoor ? 1 : 0
  name                           = "origin-backend-api"
  cdn_frontdoor_origin_group_id  = azurerm_cdn_frontdoor_origin_group.og_backend[0].id
  enabled                        = true
  certificate_name_check_enabled = true

  host_name          = azurerm_linux_web_app.api.default_hostname
  http_port          = 80
  https_port         = 443
  origin_host_header = azurerm_linux_web_app.api.default_hostname
  priority           = 1
  weight             = 1000
}

# 5. Enrutamiento HTTPS hacia el Backend
resource "azurerm_cdn_frontdoor_route" "route_backend" {
  count                         = var.enable_frontdoor ? 1 : 0
  name                          = "route-backend-api"
  cdn_frontdoor_endpoint_id     = azurerm_cdn_frontdoor_endpoint.endpoint[0].id
  cdn_frontdoor_origin_group_id = azurerm_cdn_frontdoor_origin_group.og_backend[0].id
  cdn_frontdoor_origin_ids      = [azurerm_cdn_frontdoor_origin.origin_backend[0].id]
  supported_protocols           = ["Http", "Https"]
  patterns_to_match             = ["/*"]
  forwarding_protocol           = "HttpsOnly"
  link_to_default_domain        = true
  https_redirect_enabled        = true

  depends_on = [
    azurerm_cdn_frontdoor_origin.origin_backend
  ]
}

# 6. Política de Web Application Firewall (WAF) en Front Door
resource "azurerm_cdn_frontdoor_firewall_policy" "waf" {
  count               = var.enable_frontdoor ? 1 : 0
  name                = "waf${replace(var.project_prefix, "-", "")}"
  resource_group_name = azurerm_resource_group.rg.name
  sku_name            = azurerm_cdn_frontdoor_profile.afd[0].sku_name
  enabled             = true
  mode                = "Prevention"

  # Regla personalizada de control de flujo para prevención de ataques DoS y fuerza bruta
  custom_rule {
    name                           = "RateLimitRequests"
    enabled                        = true
    priority                       = 100
    type                           = "RateLimitRule"
    action                         = "Block"
    rate_limit_duration_in_minutes = 1
    rate_limit_threshold           = 1000

    match_condition {
      match_variable     = "RequestMethod"
      operator           = "Equal"
      negation_condition = false
      match_values       = ["GET", "POST", "PUT", "DELETE"]
    }
  }
}

# 7. Asociación de la Política WAF con el Dominio del Endpoint
resource "azurerm_cdn_frontdoor_security_policy" "security" {
  count                    = var.enable_frontdoor ? 1 : 0
  name                     = "sec-policy-default"
  cdn_frontdoor_profile_id = azurerm_cdn_frontdoor_profile.afd[0].id

  security_policies {
    firewall {
      cdn_frontdoor_firewall_policy_id = azurerm_cdn_frontdoor_firewall_policy.waf[0].id

      association {
        domain {
          cdn_frontdoor_domain_id = azurerm_cdn_frontdoor_endpoint.endpoint[0].id
        }
        patterns_to_match = ["/*"]
      }
    }
  }

  depends_on = [
    azurerm_cdn_frontdoor_route.route_backend,
    azurerm_cdn_frontdoor_firewall_policy.waf
  ]
}
