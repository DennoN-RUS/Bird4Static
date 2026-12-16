#!/bin/sh

 #USER VARIABLE
ISP=ISPINPUT
#ISP_GW=$(ip route | grep -m 1 -E "via.*$ISP" | awk '{print $3}')
VPN1=VPN1INPUT
VPN2=VPN2INPUT
URLS="URLINPUT"
 #Set IPV6=0 to disable IPv6 route generation (auto-detected by default)
#IPV6=0

 #SCRIPT VARIABE
HOMEPATH=HOMEFOLDERINPUT

source $HOMEPATH/scripts/func.sh

 #CHECK IPV6
ipv6_init_func

 #GET INFO ABOUT SCRIPT
get_info_func $1

 #INIT FILES
WORK_FILES="$BLACKLIST \
            $ROUTE_FORCE_ISP $ROUTE_FORCE_VPN1 $ROUTE_FORCE_VPN2 \
            $ROUTE_BASE_VPN $ROUTE_USER_VPN \
            $ROUTE6_FORCE_ISP $ROUTE6_FORCE_VPN1 $ROUTE6_FORCE_VPN2 \
            $ROUTE6_BASE_VPN $ROUTE6_USER_VPN \
            $MD5_SUM"
INIT=$1
init_files_func $WORK_FILES

 #WAIT DNS
wait_dns_func

 #CHECK AND REPLACE VPN IN BIRD CONF
vpn_bird_func $BIRD_CONF $VPN1 $VPN2

 #BASE_LIST
curl_funk $URLS $BLACKLIST | diff_funk $BLACKLIST -
ipr_func lo $BLACKLIST 4 | diff_funk $ROUTE_BASE_VPN -
if [ "$IPV6" = "1" ] && has_ipv6_literal_func "$BLACKLIST"; then ipr_func lo $BLACKLIST 6 | diff_funk $ROUTE6_BASE_VPN -; fi

 #BASE_USER_LIST
ipr_func lo $VPNTXT 4 | diff_funk $ROUTE_USER_VPN -
if [ "$IPV6" = "1" ]; then ipr_func lo $VPNTXT 6 | diff_funk $ROUTE6_USER_VPN -; fi

 #FORCE_LIST
if [ ! -z "$ISP_GW" ]; then ISP=$ISP_GW; fi
ipr_func $ISP $ISPTXT 4 | diff_funk $ROUTE_FORCE_ISP -
ipr_func $VPN1 $VPN1TXT 4 | diff_funk $ROUTE_FORCE_VPN1 -
ipr_func $VPN2 $VPN2TXT 4 | diff_funk $ROUTE_FORCE_VPN2 -
if [ "$IPV6" = "1" ]; then
  ipr_func $ISP $ISPTXT 6 | diff_funk $ROUTE6_FORCE_ISP -
  ipr_func $VPN1 $VPN1TXT 6 | diff_funk $ROUTE6_FORCE_VPN1 -
  ipr_func $VPN2 $VPN2TXT 6 | diff_funk $ROUTE6_FORCE_VPN2 -
fi

 #RESTART BIRD
restart_bird_func

 #CHECK DUPLICATE
check_dupl_func
