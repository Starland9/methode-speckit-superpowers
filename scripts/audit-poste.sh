#!/usr/bin/env bash
# Audit du poste : mesure cœurs, mémoire, swap, disque et accélération des émulateurs, puis en déduit
# les limites de travail (lots en parallèle, processus de test, mémoire de Gradle, émulateurs).
#
# usage : audit-poste.sh          rapport lisible puis valeurs KEY=VALUE
#         audit-poste.sh --env    valeurs KEY=VALUE seulement
# Pour essayer un autre poste : AUDIT_CORES, AUDIT_RAM_GB, AUDIT_DISK_GB, AUDIT_KVM (oui/non),
# AUDIT_SWAP_PCT (pourcentage de swap utilisé), AUDIT_LOAD (charge sur une minute).
set -euo pipefail

only_env=0
[ "${1:-}" = "--env" ] && only_env=1

os=$(uname -s)
if [ "$os" = Darwin ]; then
  cores=$(sysctl -n hw.ncpu)
  ram_gb=$(( $(sysctl -n hw.memsize) / 1073741824 ))
  swap_pct=$(sysctl -n vm.swapusage | awk '{gsub("M","",$3); gsub("M","",$6); t=$3+0; u=$6+0; print (t>0)? int(u*100/t) : 0}')
  kvm=$([ "$(sysctl -n kern.hv_support 2>/dev/null || echo 0)" = 1 ] && echo oui || echo non)
else
  cores=$(nproc --all)
  ram_gb=$(awk '/^MemTotal/{print int($2/1048576 + 0.5)}' /proc/meminfo)
  swap_pct=$(awk '/^SwapTotal/{t=$2} /^SwapFree/{f=$2} END{print (t>0)? int((t-f)*100/t) : 0}' /proc/meminfo)
  kvm=$([ -r /dev/kvm ] && [ -w /dev/kvm ] && echo oui || echo non)
fi
disk_gb=$(df -Pk "$HOME" | awk 'NR==2{print int($4/1048576)}')
load=$(awk '{print int($1+0.5)}' /proc/loadavg 2>/dev/null || sysctl -n vm.loadavg | awk '{print int($2+0.5)}')

cores=${AUDIT_CORES:-$cores}
ram_gb=${AUDIT_RAM_GB:-$ram_gb}
disk_gb=${AUDIT_DISK_GB:-$disk_gb}
kvm=${AUDIT_KVM:-$kvm}
swap_pct=${AUDIT_SWAP_PCT:-$swap_pct}
load=${AUDIT_LOAD:-$load}

# Système et IDE (éditeur, serveurs de langage) gardent leur part avant tout lot.
reserve=$(( ram_gb >= 16 ? 6 : 4 ))
budget=$(( ram_gb - reserve ))
(( budget < 1 )) && budget=1

# Un lot lourd (agent, suite de tests, build) pèse jusqu'à ~5 Go ; un lot pour 4 cœurs.
by_ram=$(( budget / 5 ))
by_cpu=$(( cores / 4 ))
agents=$(( by_ram < by_cpu ? by_ram : by_cpu ))
(( agents < 1 )) && agents=1

conc=$(( cores / agents ))
(( conc > 6 )) && conc=6
by_mem=$(( budget * 10 / (agents * 6) ))   # ~0,6 Go par processus de test
(( conc > by_mem )) && conc=$by_mem
(( conc < 1 )) && conc=1

if (( ram_gb >= 24 )); then gradle=4G; kotlin=2G; meta=1G
elif (( ram_gb >= 12 )); then gradle=3G; kotlin=1536M; meta=1G
else gradle=2G; kotlin=1G; meta=512M
fi

if [ "$kvm" != oui ]; then emulators=0
elif (( budget >= 40 )); then emulators=2
else emulators=1
fi
# Sous 12 Go de marge, l'émulateur tourne seul : aucun autre lot lourd pendant ce temps.
emulator_alone=$([ "$emulators" -ge 1 ] && (( budget < 12 )) && echo oui || echo non)

warnings=()
(( swap_pct >= 50 )) && warnings+=("swap déjà utilisé à ${swap_pct} % : chercher les processus orphelins avant de lancer des lots")
(( disk_gb < 20 )) && warnings+=("${disk_gb} Go libres seulement : émulateurs, builds et caches Gradle en demandent 20 au moins")
[ "$kvm" != oui ] && warnings+=("pas d'accélération matérielle pour l'émulateur : tests sur un téléphone de test branché, ou sur un autre poste")
(( load > cores )) && warnings+=("charge actuelle ${load} pour ${cores} cœurs : un autre travail tourne déjà")

if (( only_env == 0 )); then
  echo "Poste : $os, $cores cœurs, $ram_gb Go de RAM (marge de travail $budget Go), swap utilisé à $swap_pct %, $disk_gb Go libres, accélération émulateur : $kvm"
  echo "Conseil : $agents lot(s) lourd(s) en même temps, flutter test sur $conc processus, Gradle $gradle et Kotlin $kotlin, $emulators émulateur(s) (seul : $emulator_alone)"
  for w in ${warnings[@]+"${warnings[@]}"}; do echo "Attention : $w"; done
  echo
fi
cat <<EOF
AGENTS_MAX=$agents
FLUTTER_TEST_CONCURRENCY=$conc
GRADLE_JVMARGS=-Xmx$gradle -XX:MaxMetaspaceSize=$meta -XX:ReservedCodeCacheSize=512m -XX:+HeapDumpOnOutOfMemoryError
KOTLIN_DAEMON_JVMARGS=-Xmx$kotlin
EMULATORS_MAX=$emulators
EMULATOR_ALONE=$emulator_alone
EOF
