#!/bin/sh

PATH=/opt/bin:/opt/sbin:/sbin:/bin:/usr/sbin:/usr/bin

start_ipv4(){
	if [ -z "$(ip rule | awk '/^30020/')" ]; then
		ip rule add table 1020 priority 30020
	fi
	if [ -z "$(ip rule | awk '/^30021/')" ]; then
		ip rule add table 1021 priority 30021
	fi
	if [ -z "$(ip rule | awk '/^30022/')" ]; then
		ip rule add table 1022 priority 30022
	fi
}

stop_ipv4(){
	if [ -n "$(ip rule | awk '/^30020/')" ]; then
		ip rule del table 1020
	fi
	if [ -n "$(ip rule | awk '/^30021/')" ]; then
		ip rule del table 1021
	fi
	if [ -n "$(ip rule | awk '/^30022/')" ]; then
		ip rule del table 1022
	fi
}

start_ipv6(){
	if [ -z "$(ip -6 rule 2>/dev/null | awk '/^30020/')" ]; then
		ip -6 rule add table 2020 priority 30020 2>/dev/null
	fi
	if [ -z "$(ip -6 rule 2>/dev/null | awk '/^30021/')" ]; then
		ip -6 rule add table 2021 priority 30021 2>/dev/null
	fi
	if [ -z "$(ip -6 rule 2>/dev/null | awk '/^30022/')" ]; then
		ip -6 rule add table 2022 priority 30022 2>/dev/null
	fi
}

stop_ipv6(){
	if [ -n "$(ip -6 rule 2>/dev/null | awk '/^30020/')" ]; then
		ip -6 rule del table 2020 2>/dev/null
	fi
	if [ -n "$(ip -6 rule 2>/dev/null | awk '/^30021/')" ]; then
		ip -6 rule del table 2021 2>/dev/null
	fi
	if [ -n "$(ip -6 rule 2>/dev/null | awk '/^30022/')" ]; then
		ip -6 rule del table 2022 2>/dev/null
	fi
}

start(){
	start_ipv4
	start_ipv6
}

stop(){
	stop_ipv4
	stop_ipv6
}

case "$1" in
	start)
	start
	;;

	stop | kill)
	stop
	;;

	restart)
	stop
	sleep 5
	start
	;;
	*)
	echo "Usage: $0 {start|stop|kill|restart}"
	;;
esac 
