#!/usr/bin/env bash

set -euo pipefail

echo "Configuring Cilium to exclude high-cardinality sandbox labels..."

# Fetch existing labels from the configmap, if any
EXISTING_LABELS=$(kubectl get configmap cilium-config -n kube-system -o jsonpath='{.data.labels}' 2>/dev/null || echo "")

# The labels we want to ensure are excluded
EXCLUDED_LABELS="!warmpool !agents.x-k8s.io/sandbox-name-hash !pool"

COMBINED_LABELS="$EXISTING_LABELS"

# Append labels only if they aren't already present
for label in $EXCLUDED_LABELS; do
  if [[ ! "$COMBINED_LABELS" == *"$label"* ]]; then
    if [ -z "$COMBINED_LABELS" ]; then
      COMBINED_LABELS="$label"
    else
      COMBINED_LABELS="$COMBINED_LABELS $label"
    fi
  fi
done

# Patch the ConfigMap
kubectl patch configmap cilium-config -n kube-system --type merge -p "{\"data\":{\"labels\":\"$COMBINED_LABELS\"}}"

echo "Restarting Cilium daemonset to apply changes..."
kubectl rollout restart ds/cilium -n kube-system
kubectl rollout status ds/cilium -n kube-system

echo "Successfully configured the cluster for scalable sandboxes!"
