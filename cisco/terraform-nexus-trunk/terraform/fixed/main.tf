resource "nxos_physical_interface" "trunk" {
  physical_interfaces = {
    "eth1/1" = {
      layer       = "Layer2"
      mode        = "trunk"
      # the complete allowed list, not an "add": keep the VLANs already on the trunk
      trunk_vlans = "10,20,30"
    }
  }
}
