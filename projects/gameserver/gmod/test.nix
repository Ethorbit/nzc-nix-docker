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

{ ... }:

{
    project = "gameserver/gmod";
    module = { ... }: {
        nzc.instance = {
            user = {
                uid = 4000;
                gid = 4000;
            };

            network.ports = {
                query.number = 27015;
                client.number = 27015;
            };

            storage.timezone.enable = true;

            storage.volumes = {
                gmod = {
                    volume = "gmod";
                };

                shared = {
                    volume = "test_gmod_shared";
                    scope = "global";
                };
            };
        };
    };
}
