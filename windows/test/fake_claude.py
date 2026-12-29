"""A pretend Claude Code for the test: same messages, no account, no network."""
import json
import sys
import time

sys.stdout.reconfigure(encoding="utf-8")
sys.stdin.reconfigure(encoding="utf-8")
ANSWER = """The file is ready to *try*.

```python
for i in range(3):
    print("hello", i)  # ğüşöçı
```

| Step | Status |
|---|---|
| Write | **done** |
"""


def out(**o):
    print(json.dumps(o, ensure_ascii=False), flush=True)


def event(**e):
    out(type="stream_event", event=e, parent_tool_use_id=None)


for line in sys.stdin:
    o = json.loads(line)
    if o["type"] == "control_request":
        r = {"account": {"subscriptionType": "Claude Pro"}, "commands": [{"name": "compact", "description": "Summarize"}],
             "models": [{"value": "default", "displayName": "Default", "description": "Recommended"}, {"value": "haiku", "displayName": "Haiku", "description": "Fast"}]}
        if o["request"]["subtype"] == "stop_task":
            out(type="system", subtype="background_tasks_changed", tasks=[])
        out(type="control_response", response={"subtype": "success", "request_id": o["request_id"], "response": r if o["request"]["subtype"] == "initialize" else {}})
    elif o["type"] == "user":
        out(type="system", subtype="init", session_id="test-1")
        out(type="rate_limit_event", rate_limit_info={"unifiedWindows": {"five_hour": {"utilization": .34, "resetsAt": time.time() + 7000}, "seven_day": {"utilization": .41, "resetsAt": time.time() + 200000}}})
        what = {"file_path": "C:\\Projects\\hello.py", "content": "for i in range(3):\n    print('hello', i)"}
        out(type="assistant", message={"id": "a1", "content": [{"type": "tool_use", "id": "t1", "name": "Write", "input": what}]}, parent_tool_use_id=None)
        out(type="control_request", request_id="q1", request={"subtype": "can_use_tool", "tool_name": "Write", "input": what, "permission_suggestions": [{"type": "addRules", "rules": [{"toolName": "Write"}], "behavior": "allow", "destination": "session"}]})
    elif o["type"] == "control_response":
        ok = o["response"]["response"]["behavior"] == "allow"
        out(type="user", message={"content": [{"type": "tool_result", "tool_use_id": "t1", "content": "done" if ok else "denied", "is_error": not ok}]}, parent_tool_use_id=None)
        event(type="message_start", message={"id": "m1"})
        event(type="content_block_start", index=0, content_block={"type": "text", "text": ""})
        for i in range(0, len(ANSWER), 6):
            event(type="content_block_delta", index=0, delta={"type": "text_delta", "text": ANSWER[i:i + 6]})
            time.sleep(.01)
        event(type="content_block_stop", index=0)
        out(type="result", subtype="success", result="")
        out(type="system", subtype="background_tasks_changed", tasks=[{"task_id": "b1", "task_type": "local_bash", "description": "python -m http.server"}])
