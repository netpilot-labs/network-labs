resource "nxos_physical_interface" "trunk" {
  physical_interfaces = {
    "eth1/1" = {
      layer       = "Layer2"
      mode        = "trunk"
      trunk_vlans = "30"
    }
  }
}
