#!/bin/bash

#IMPORTANT: This will remove configs for domains that don't exist in Plesk
#If there could be backups needed for removed domains, do not run this as is
#e.g.: owner=domain70 becomes owner=domain11

function update_config_file {
	local config_file=$1
	if [ -z "$config_file" ] || [[ ! -f "$config_file" ]]; then
		echo "Config file not found: $config_file"
		return 1
	fi
	domain=$(awk -F "=" '/url-domain/ {print $2}' $config_file)
	ID=$(plesk db -Ne"SELECT id FROM domains WHERE name LIKE '$domain'")
	if [ -z "$ID" ]; then
		echo "Config file is for non-existent domain. Removing $config_file"
		rm -f $config_file
		return 1
	fi
	if ! grep -q "owner=domain$ID" $config_file; then
		echo "Updating domain $domain to new ID $ID in config file"
		sed -i "s/owner=domain[0-9]\+/owner=domain$ID/" $config_file
	fi
}

echo "Fixing Installatron app config domain owner IDs"
for config_file in $(ls /var/www/vhosts/*/.appdata/current/*); do
	update_config_file $config_file
done

echo "Fixing Installatron backup config owner IDs"
for config_file in $(ls /var/www/vhosts/*/.appdata/backups/*); do
	update_config_file $config_file
done

echo "Running Installatron Cache Update"
DATE=$(date -I)
mv -f /var/installatron/data.db /var/installatron/data.db.bak$DATE
rm -f /var/installatron/data.db-*
/usr/local/installatron/installatron --repair --recache
/usr/local/installatron/installatron --send-update-report