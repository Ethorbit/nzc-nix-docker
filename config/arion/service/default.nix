# LICENSE HEADER MANAGED BY add-license-header
#
# Copyright (C) 2026 Ethorbit
#
# This file is part of nZC.
#
# nZC is free software: you can redistribute it and/or
# modify it under the terms of the GNU General Public License
# as published by the Free Software Foundation, either version 3
# of the License, or (at your option) any later version.
#
# nZC is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.
# See the GNU General Public License for more details.
#
# You should have received a copy of the
# GNU General Public License along with nZC.
# If not, see <https://www.gnu.org/licenses/>.
#

{ config, lib, ... }:
let
    instance = config.nzc.instance;
    limit = instance.limit;
    storage = instance.storage;
in
{
    imports = [
        ./presets/permissions.nix
    ];

    warnings = (if limit.enable != true then [ ''
    WARNING: Resource limits are disabled for this instance!

    nZC highly recommends limiting resources when running multiple
    projects to prevent resource hogging and achieve maximum performance!

    Set limit.enable to True.
    Then configure these:
    ${builtins.concatStringsSep "\n" (builtins.attrNames limit)}
    '' ] else []) ++ (if storage.lxcfs.enable != true then [ ''
    WARNING: lxcfs is disabled for this instance!

    Containerized programs will see the host's resources (CPU, memory)
    rather than the container's own limits, which can cause incorrect
    self-tuning behavior.

    nZC highly recommends enabling this to achieve maximum performance!
    
    Set storage.lxcfs.enable to True.
    Then make sure lxcfs is running on the host:
      sudo systemctl enable lxcfs --now
    '' ] else [])
    ++ (if storage.timezone.enable != true then [ ''
    WARNING: Timezone syncing is disabled, containers will see UTC instead of host time.
    Set storage.timezone.enable to True to sync time with the host.
'' ] else []);

    nzc.arion.defaults.service = {
        extra_hosts = (if instance.network.exposeHostGateway then [
            "host.docker.internal:host-gateway"
        ] else []);
        volumes = let
            lxcfs = instance.storage.lxcfs;
            timezone = instance.storage.timezone;
        in map (
            volume: "${volume.host}:${volume.container}${if volume.readonly then ":ro" else ":rw"}"
        ) ((if lxcfs.enable then lxcfs.volumes else []) ++ (if timezone.enable then timezone.volumes else []));

        labels = instance.labels // (if limit.enable then {
            "com.docker-tc.enabled" = "1";
            "com.docker-tc.limit" = "${toString limit.bandwidth}mbps";
        } else {});
    } // (
        if limit.enable then {
            cpuset = builtins.concatStringsSep "," (map toString limit.cpu.threads);
            cpu_shares = toString limit.cpu.weight;
            mem_limit = "${toString limit.memory}M";

            blkio_config = let
                disk = limit.disk;
            in if disk != [] then {
                device_read_bps = map (disk: {
                    path = disk.device;
                    rate = "${toString disk.read.speed}mb";
                }) disk;
                device_write_bps = map (disk: {
                    path = disk.device;
                    rate = "${toString disk.write.speed}mb";
                }) disk;
                device_read_iops = map (disk: {
                    path = disk.device;
                    rate = disk.read.iops;
                }) disk;
                device_write_iops = map (disk: {
                    path = disk.device;
                    rate = disk.write.iops;
                }) disk;
            } else {};
        } // (lib.optionalAttrs (limit.cpu.quota != null) {
            cpus = toString limit.cpu.quota;
        })  else {}
    );

    nzc.arion.defaults.mkService = svc:
        let d = config.nzc.arion.defaults.service; in
        d // svc // {
            volumes = (d.volumes or []) ++ (svc.volumes or []);
            extra_hosts = (d.extra_hosts or []) ++ (svc.extra_hosts or []);
            labels = (d.labels or {}) // (svc.labels or {});
        };
}
