/interface list add name=mgmt
/interface list member add list=mgmt interface=ether2
/interface bridge add name=br-after
/ip address add address=10.0.12.1/24 interface=ether2
/snmp community add name=labcomm
