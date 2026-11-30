# Used by scripts/install.sh. Takes a settings.json on stdin and --arg wrapper <path>:
# sets .statusLine and removes only the hooks that earlier installs wrote for the removed
# voice-reminder plugin (command under omystatusline/plugins/voice-reminder/).
# Everything else is left exactly as it was: other hooks, groups or events that were
# already empty, and values of an unexpected type. It never errors on odd-shaped input.

def legacy:
  type == "object"
  and ((.command | type) == "string")
  and (.command | contains("omystatusline/plugins/voice-reminder/"));

# Drop legacy hooks from one group; drop the group only if it became empty because of that.
def clean_group:
  if type == "object" and (.hooks | type) == "array" then
    .hooks as $before
    | .hooks |= map(select(legacy | not))
    | if ($before | length) > 0 and (.hooks | length) == 0 then empty else . end
  else . end;

def clean_event:
  if (.value | type) == "array" then
    .value as $before
    | .value |= [.[] | clean_group]
    | if ($before | length) > 0 and (.value | length) == 0 then empty else . end
  else . end;

.statusLine = {"type": "command", "command": $wrapper, "padding": 0}
| if (.hooks | type) == "object" then
    .hooks as $before
    | .hooks |= with_entries(clean_event)
    | if ($before | length) > 0 and (.hooks | length) == 0 then del(.hooks) else . end
  else . end
