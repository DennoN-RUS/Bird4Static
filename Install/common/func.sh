 #SCRIPT VARIABLE
SYSTEM_FOLDER=SYSTEMFOLDERINPUT
BLACKLIST=$HOMEPATH/lists/antifilter.list
ROUTE_FORCE_ISP=$SYSTEM_FOLDER/etc/bird4-force-isp.list
ROUTE_FORCE_VPN1=$SYSTEM_FOLDER/etc/bird4-force-vpn1.list
ROUTE_FORCE_VPN2=$SYSTEM_FOLDER/etc/bird4-force-vpn2.list
ROUTE_BASE_VPN=$SYSTEM_FOLDER/etc/bird4-base-vpn.list
ROUTE_USER_VPN=$SYSTEM_FOLDER/etc/bird4-user-vpn.list
ROUTE6_FORCE_ISP=$SYSTEM_FOLDER/etc/bird6-force-isp.list
ROUTE6_FORCE_VPN1=$SYSTEM_FOLDER/etc/bird6-force-vpn1.list
ROUTE6_FORCE_VPN2=$SYSTEM_FOLDER/etc/bird6-force-vpn2.list
ROUTE6_BASE_VPN=$SYSTEM_FOLDER/etc/bird6-base-vpn.list
ROUTE6_USER_VPN=$SYSTEM_FOLDER/etc/bird6-user-vpn.list
BIRD_CONF=$SYSTEM_FOLDER/etc/bird.conf
VPNTXT=$HOMEPATH/lists/user-vpn.list
VPN1TXT=$HOMEPATH/lists/user-vpn1.list
VPN2TXT=$HOMEPATH/lists/user-vpn2.list
ISPTXT=$HOMEPATH/lists/user-isp.list
MD5_SUM=$HOMEPATH/scripts/sum.md5

 #IPV6 SUPPORT
ipv6_support_func() {
  [ -f /proc/net/if_inet6 ] || return 1
  command -v iprange >/dev/null 2>&1 || return 1
  iprange --has-ipv6 >/dev/null 2>&1
}

ipv6_init_func() {
  if [ -z "${IPV6:-}" ]; then
    if ipv6_support_func; then IPV6=1; else IPV6=0; fi
  elif [ "${IPV6:-}" = "1" ] && ! ipv6_support_func; then
    echo "IPv6 is not supported by iprange or kernel, disabling IPv6 route generation" >&2
    IPV6=0
  fi
}

 #INFO VARIABLE
VERSION=VERSIONINPUT
SCRIPT_FILE=SCRIPTSINPUT/add-bird4_routes.sh
VCONF=CONFINPUT
VHOMEPATH="$(awk -F= '/^HOMEPATH=/{print $2}' $SCRIPT_FILE)"
VMODE=MODEINPUT
VURLS="$(awk -F= '/^URLS=/{print $2}' $SCRIPT_FILE)"
VBGP_IP=BPGIPINPUT && VBGP_AS=BGPASINPUT
VISP="$(awk -F= '/^ISP=/{print $2}' $SCRIPT_FILE)"
VISP_GW="$(awk -F= '/^ISP_GW=/{print $2}' $SCRIPT_FILE)"
VVPN1="$(awk -F= '/^VPN1=/{print $2}' $SCRIPT_FILE)"
VVPN2="$(awk -F= '/^VPN2=/{print $2}' $SCRIPT_FILE)"

 #GET INFO
get_info_func() {
  if [[ "$1" == "-v" ]]; then
    echo "VERSION=$VERSION"
    echo "CONF=$VCONF"
    if [ $VCONF == 1 ]; then echo -e " Use one vpn\n ISP=$VISP VPN=$VVPN1"; else echo -e " Use double vpn\n ISP=$VISP VPN1=$VVPN1 VPN2=$VVPN2"; fi
    echo "MODE=$VMODE"
    if [ $VMODE == 1 ]; then echo -e " Download mode\n URLS=$VURLS";
    elif [ $VMODE == 2 ]; then echo -e " BGP mode\n IP=$VBGP_IP AS=$VBGP_AS";
    else echo " File mode"
    fi
    if [ "${IPV6:-}" = "1" ]; then echo "IPV6=on"; else echo "IPV6=off"; fi
    exit
  elif [[ "$1" == "-d" ]]; then DEBUG=1; fi
}

 #INIT FILES FUNCTION
init_files_func() {
  if [[ "$DEBUG" == 1 ]]; then echo -e "\n########### $(date) STEP_2: add init files ###########\n" >&2; fi
  for file in $@; do if [ ! -f $file ]; then touch $file; fi; done
  if [[ "$INIT" == "-i" ]]; then exit; fi
}

 #CHECK IPV6 LITERAL IN FILE
has_ipv6_literal_func() {
  [ -n "$1" ] && [ -f "$1" ] && grep -qE '([0-9A-Fa-f]{0,4}:){2,}' "$1"
}

 #WAIT DNS FUNCTION
wait_dns_func() {
  if [[ "$DEBUG" == 1 ]]; then echo -e "\n########### $(date) STEP_1: wait dns ###########\n" >&2; fi
  until ADDRS=$(dig +short google.com @localhost -p 53) && [ -n "$ADDRS" ] > /dev/null 2>&1; do sleep 5; done 
} 

 #check VPN in bird config
vpn_bird_func() {
  if [ "$(grep -c "ifname = \"$2\"; #MARK_VPN1" $1)" == 0 ]; then sed -i '/#MARK_VPN1/s/".*"/"'$2'"/' $1; fi
  if [ "$#" == 2 ]; then
    if [ "$(grep -c "interface \"$2\"" $1)" == 0 ]; then sed -i '/interface/s/".*"/"'$2'"/' $1; fi
  elif [ "$#" == 3 ]; then
    if [ "$(grep -c "interface \"$2\", \"$3\"" $1)" == 0 ]; then sed -i '/interface/s/".*", ".*"/"'$2'", "'$3'"/' $1; fi
    if [ "$(grep -c "ifname = \"$3\"; #MARK_VPN2" $1)" == 0 ]; then sed -i '/#MARK_VPN2/s/".*"/"'$3'"/' $1; fi
  fi
}

 #CURL FUNCTION
curl_funk() {
  for var in $@; do
    if [ $(echo "$var" | grep -cE '^(ht|f)t(p|ps)://') != 0 ]; then cur_url=$(echo "$cur_url $var"); else last=$var; fi
  done
  if curl -sk $cur_url | grep -qE '(([0-9]{1,3}\.){3}[0-9]{1,3}|([0-9A-Fa-f]{0,4}:){2,})'; then curl -sk $cur_url | sort ; else cat $last; fi
}

 #DIFF FUNCTION
diff_funk() {
  if [[ "$DEBUG" == 1 ]]; then
    patch_file=/tmp/patch_$(echo $1 | awk -F/ '{print $NF}')
    echo -e "\n########### $(date) STEP_3: diff $(echo $1 | awk -F/ '{print $NF}' ) ###########\n" >&2
    diff -u $1 $2 > $patch_file
    cat $patch_file && patch $1 $patch_file
    rm $patch_file
  else
    diff -u $1 $2 | patch $1 -
  fi
}

 #RETRY CMD FUNCTION
retry_cmd_func() {
  local label="$1"
  local cur_as="$2"
  shift 2

  local attempt rc delay=1

  for attempt in 1 2 3; do
    [[ "$DEBUG" == 1 ]] && echo "$label: request for $cur_as, attempt $attempt/3" >&2

    "$@" 2>/dev/null
    rc=$?

    if [[ $rc -eq 0 ]]; then
      [[ "$DEBUG" == 1 ]] && echo "$label: request for $cur_as succeeded on attempt $attempt/3" >&2
      return 0
    fi

    if [[ $attempt -lt 3 ]]; then
      [[ "$DEBUG" == 1 ]] && echo "$label: request for $cur_as failed with rc=$rc, retry in ${delay}s" >&2
      sleep "$delay"
      delay=$((delay * 2))
    else
      [[ "$DEBUG" == 1 ]] && echo "$label: request for $cur_as failed permanently, rc=$rc" >&2
    fi
  done

  return "$rc"
}

 #LOG SOURCE RESULT FUNCTION
log_source_result_func() {
  local label="$1"
  local cur_as="$2"
  local result="$3"
  local family="${4:-4}"
  local family_name="IPv$family"

  [[ "$DEBUG" != 1 ]] && return 0

  if [[ -n "$result" ]]; then
    echo "$label: $family_name prefixes found for $cur_as" >&2
  else
    echo "$label: no $family_name prefixes for $cur_as" >&2
  fi
}
 #GET PREFIXES FROM RIPE FUNCTION
get_prefixes_ripe_func() {
  local cur_as="$1"
  local family="${2:-4}"
  local pattern="."
  local result

  if [ "$family" = "6" ]; then pattern=":"; fi

  result="$(
    retry_cmd_func "RIPE" "$cur_as" \
      curl -fsSk "https://stat.ripe.net/data/announced-prefixes/data.json?resource=$cur_as" |
      jq -r --arg pattern "$pattern" '.data.prefixes[]? | select(.prefix? and (.prefix | contains($pattern))) | .prefix'
  )"

  log_source_result_func "RIPE" "$cur_as" "$result" "$family"
  printf '%s\n' "$result"
}

 #GET PREFIXES FROM ROUTEVIEWS FUNCTION
get_prefixes_routeviews_func() {
  local cur_as="$1"
  local family="${2:-4}"
  local cur_as_num="${cur_as#AS}"
  local result

  result="$(
    retry_cmd_func "RouteViews" "$cur_as" \
      curl -fsSk "https://api.routeviews.org/guest/asn/$cur_as_num?af=$family" |
      jq -r '.[]?'
  )"

  log_source_result_func "RouteViews" "$cur_as" "$result" "$family"
  printf '%s\n' "$result"
}

 #GET PREFIXES FROM RADB FUNCTION
get_prefixes_radb_func() {
  local cur_as="$1"
  local family="${2:-4}"
  local result

  result="$(
    retry_cmd_func "RADB" "$cur_as" \
      whois -h whois.radb.net -- "-i origin $cur_as" |
      awk -v family="$family" '
        /^route:/ && family != 6 { print $2 }
        /^route6:/ && family == 6 { print $2 }
      '
  )"

  log_source_result_func "RADB" "$cur_as" "$result" "$family"
  printf '%s\n' "$result"
}

 #GET AS LIST FUNCTION
get_as_func() {
  local input_file="$1"
  local family="${2:-4}"
  local as_list
  local cur_as
  local result

  as_list="$(awk '/^AS([0-9]{1,6})/{print $1}' "$input_file" | tr -d '\r')"

  if [[ -z "$as_list" ]]; then
    cat "$input_file"
    return 0
  fi

  [[ "$DEBUG" == 1 ]] && echo -e "\n########### STEP_X: get AS from file $(basename "$input_file") (IPv$family) ###########\n" >&2

  for cur_as in $as_list; do
    [[ "$DEBUG" == 1 ]] && echo -e "\n$cur_as" >&2

    result="$(get_prefixes_routeviews_func "$cur_as" "$family")"
    [[ -z "$result" ]] && result="$(get_prefixes_ripe_func "$cur_as" "$family")"
    [[ -z "$result" ]] && result="$(get_prefixes_radb_func "$cur_as" "$family")"

    if [[ -n "$result" ]]; then
      if [ "$family" = "6" ]; then
        [[ "$DEBUG" == 1 ]] && printf '%s\n' "$result" | grep -xv '::/0' | iprange -6 - >&2
        printf '%s\n' "$result" | grep -xv '::/0' | iprange -6 -
      else
        [[ "$DEBUG" == 1 ]] && printf '%s\n' "$result" | grep -xv '0\.0\.0\.0/0' | iprange - >&2
        printf '%s\n' "$result" | grep -xv '0\.0\.0\.0/0' | iprange -
      fi
    else
      [[ "$DEBUG" == 1 ]] && echo "No IPv$family prefixes found for $cur_as in any source" >&2
    fi
  done

  awk '!/^AS([0-9]{1,6})/{print $0}' "$input_file"
}

 #IPRANGE FUNCTION
ipr_func() {
  local gw="$1"
  local input="$2"
  local family="${3:-4}"
  local cur_gw
  local ipr_verb=""
  local ipr_suffix_ips="/32"
  local gw_is_ipv4=""
  local gw_is_ipv6=""

  if echo "$gw" | grep -qE '^([0-9]{1,3}\.){3}[0-9]{1,3}$'; then gw_is_ipv4=1; fi
  if echo "$gw" | grep -qE '^[0-9A-Fa-f:]*:[0-9A-Fa-f:]*:[0-9A-Fa-f:]*(%[A-Za-z0-9_.-]+)?$'; then gw_is_ipv6=1; fi

  if [ "$family" = "6" ]; then
    ipr_suffix_ips="/128"
    if [ -n "$gw_is_ipv4" ]; then
      [[ "$DEBUG" == 1 ]] && echo "IPv6 routes for $input are skipped: $gw is an IPv4 gateway" >&2
      return 0
    fi
  elif [ -n "$gw_is_ipv6" ]; then
    [[ "$DEBUG" == 1 ]] && echo "IPv4 routes for $input are skipped: $gw is an IPv6 gateway" >&2
    return 0
  fi

  if [ -n "$gw_is_ipv4" ] || [ -n "$gw_is_ipv6" ]; then
    cur_gw="$gw"
  else
    cur_gw="\"$gw\""
  fi

  if [[ "$DEBUG" == 1 ]]; then
    ipr_verb="-v"
    echo -e "\n########### $(date) STEP_4: ipr func file $(echo $input | awk -F/ '{print $NF}' ) (IPv$family) ###########\n" >&2
  fi

  if [ "$family" = "6" ]; then
    get_as_func "$input" "$family" |
      iprange $ipr_verb --dns-silent --print-prefix "route " --print-suffix-nets " via $cur_gw;" --print-suffix-ips "$ipr_suffix_ips via $cur_gw;" -6 - |
      sed '/^route ::[fF][fF][fF][fF]:/d'
  else
    get_as_func "$input" "$family" |
      iprange $ipr_verb --print-prefix "route " --print-suffix-nets " via $cur_gw;" --print-suffix-ips "$ipr_suffix_ips via $cur_gw;" -
  fi
}

 #RESTART BIRD FUNCTION
restart_bird_func() {
  if [[ "$DEBUG" == 1 ]]; then echo -e "\n########### $(date) STEP_5: restart bird ###########\n" >&2; fi
  if [ "$(cat $MD5_SUM)" != "$(md5sum $SYSTEM_FOLDER/etc/bird*)" ]; then
    md5sum $SYSTEM_FOLDER/etc/bird* > $MD5_SUM
    echo "Restarting bird"
    killall -s SIGHUP bird
  fi
}

 #CHECK DUPLICATE IN ROUTES FUNCTION
check_dupl_func(){
  local family
  local files
  local dupl_route

  for family in 4 6; do
    files="$SYSTEM_FOLDER/etc/bird${family}-force-*.list"
    dupl_route=$(sort $files | awk 'NF >= 2 {print $2}' | uniq -d | grep -F -f - $files)
    if [[ -n "$dupl_route" ]]; then
      echo "DUPLICATE IN FILES (IPv$family)"
      echo $dupl_route | sed 's/; /;\n/g' -
    fi
  done
}
