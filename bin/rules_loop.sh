#!/usr/bin/env bash

# Copyright 2008, 2009, 2010, 2011, 2012 Roland Olbricht
#
# This file is part of Overpass_API.
#
# Overpass_API is free software: you can redistribute it and/or modify
# it under the terms of the GNU Affero General Public License as
# published by the Free Software Foundation, either version 3 of the
# License, or (at your option) any later version.
#
# Overpass_API is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU General Public License for more details.
#
# You should have received a copy of the GNU Affero General Public License
# along with Overpass_API.  If not, see <http://www.gnu.org/licenses/>.

if [[ -z $1 ]]; then
	{
		echo "Usage: $0 database_dir [desired_cpu_load]"
		exit 0
	}
fi

CPU_LOAD=${2:-100}
DB_DIR="$1"
if [[ ! ${DB_DIR:0:1} == "/" ]]; then
	{
		DB_DIR="$(pwd)/$DB_DIR"
	}
fi

EXEC_DIR="$(dirname "$0")/"
if [[ ! ${EXEC_DIR:0:1} == "/" ]]; then
	{
		EXEC_DIR="$(pwd)/$EXEC_DIR"
	}
fi

pushd "$EXEC_DIR" || exit 1

CONSECUTIVE_FAILURES=0

while true; do
	{
		START=$(date +%s)
		echo "$(date '+%F %T'): update started" >>"$DB_DIR/rules_loop.log"
		if ./osm3s_query --progress --rules <"$DB_DIR/rules/areas.osm3s" 2>&1; then
			echo "$(date '+%F %T'): update finished successfully" >>"$DB_DIR/rules_loop.log"
			CONSECUTIVE_FAILURES=0
		else
			EXIT_CODE=$?
			CONSECUTIVE_FAILURES=$((CONSECUTIVE_FAILURES + 1))
			echo "$(date '+%F %T'): update FAILED (exit code $EXIT_CODE, consecutive failures: $CONSECUTIVE_FAILURES)" >>"$DB_DIR/rules_loop.log"
			echo "Area rules query failed with exit code $EXIT_CODE (failure #$CONSECUTIVE_FAILURES)"
			if [[ $CONSECUTIVE_FAILURES -ge 3 ]]; then
				BACKOFF=$((30 * CONSECUTIVE_FAILURES))
				BACKOFF=$((BACKOFF > 600 ? 600 : BACKOFF))
				echo "Multiple consecutive failures, backing off for ${BACKOFF}s"
				sleep "$BACKOFF"
				continue
			fi
		fi
		WORK_TIME=$(($(date +%s) - START))
		SLEEP_TIME=$((WORK_TIME * 100 / CPU_LOAD - WORK_TIME))
		# let SLEEP_TIME be at least 3 seconds
		SLEEP_TIME=$((SLEEP_TIME < 3 ? 3 : SLEEP_TIME))
		echo "It took $WORK_TIME to run the loop. Desired load is: ${CPU_LOAD}%. Sleeping: $SLEEP_TIME"
		sleep "$SLEEP_TIME"
	}
done
