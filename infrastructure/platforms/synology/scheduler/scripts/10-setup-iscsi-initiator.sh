#!/bin/sh

# Fix udev rules for iSCSI devices to match standard conve
cat << 'EOF' >> /lib/udev/script/iscsi-add.sh
# create a symbolic link to the device node in /dev/disk/by-path
addr=`cat /sys/class/iscsi_connection/connection${session}:0/persistent_address`
port=`cat /sys/class/iscsi_connection/connection${session}:0/persistent_port`
lun=`echo ${DEVPATH} | awk -F "/" '{print $7}' | awk -F ":" '{print $4}'`
mkdir -p /dev/disk/by-path
ln -s /dev/${DEVNAME} /dev/disk/by-path/ip-${addr}:${port}-iscsi-${iqn}-lun-${lun}
EOF

cat << 'EOF' >> /lib/udev/script/iscsi-remove.sh
# remove the symbolic link to the device node in /dev/disk/by-path
addr=`cat /sys/class/iscsi_connection/connection${session}:0/persistent_address`
port=`cat /sys/class/iscsi_connection/connection${session}:0/persistent_port`
lun=`echo ${DEVPATH} | awk -F "/" '{print $7}' | awk -F ":" '{print $4}'`
rm /dev/disk/by-path/ip-${addr}:${port}-iscsi-${iqn}-lun-${lun}
EOF

#  Start iscsid service
systemctl start iscsid
