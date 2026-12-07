/interface bridge add name=br-user
/ip address add address=10.0.12.1/24 interface=ether2
/ip service set api vrf=main
/snmp community add name=labcomm
