terraform {
  required_providers {
    nxos = {
      source  = "CiscoDevNet/nxos"
      version = "0.24.1"
    }
  }
}

# url, username and password come from the NXOS_URL, NXOS_USERNAME and NXOS_PASSWORD
# environment variables, so no login is stored in these files.
provider "nxos" {
  insecure = true
}
