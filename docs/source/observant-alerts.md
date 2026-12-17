# Arrival messages and Home Assistant

ObservANT can report every visit to another program. This page shows the events and a Home Assistant setup that sends a
phone message with the picture.

## Arrival picture, video and webhook

Set `notify_url` in `observant.toml`. The service then posts JSON there:

```json
{"event": "arrived", "name": "ObservANT", "time": 1791763273, "class": "cat",
 "detections": 2, "best_score": 0.76, "snapshot": "/arrival.jpg"}
{"event": "clip", "name": "ObservANT", "time": 1791763273,
 "best_score": 0.76, "clip": "/arrival.mp4", "snapshot": "/arrival.jpg"}
{"event": "left", "name": "ObservANT", "time": 1791763375, "stayed_s": 42,
 "arrived": 1791763273, "best_score": 0.76}
```

- `clip` follows about 10 s after the arrival, `left` a minute after the last sighting.
- `?t=<time>` behind `/arrival.jpg` and `/arrival.mp4` gives that arrival's own files. The last five are kept, so a later
  false alarm never replaces the picture in an older message.
- A failed delivery is tried again for about three minutes, in order. An event older than ten minutes is dropped.
- The log names only the address's host, because a webhook's path is often its secret.
- The video starts 3 s before the arrival and is about 1 MB of H.264. `clip_seconds` sets its length, up to 60; `0`
  records none. Waiting frames take about 46 MB of memory for 10 s.

## Home Assistant

This automation sends the arrival with its picture, then adds the video to the same message:

```yaml
# automations.yaml; both secrets live in secrets.yaml, so this file can be committed.
- id: catcam_arrival_notification
  alias: Katze ist da (Cat Cam)
  mode: parallel        # the clip's update must not wait behind the arrival's run
  max: 40
  triggers:
    - trigger: webhook
      webhook_id: !secret catcam_webhook_id   # notify_url ends in this
      allowed_methods: [POST]
      local_only: true
  variables:
    catcam: !secret catcam_base_url           # e.g. http://<cat-cam-host>:8080
    video: "{{ trigger.json.event == 'clip' }}"
  conditions:
    - condition: template
      value_template: >-
        {{ trigger.json.event in ['arrived', 'clip']
           and (trigger.json.best_score | float(0)) >= 0.45 }}
  actions:
    - action: notify.mobile_app_<phone>
      data:
        title: "🐱 Katze ist da"
        message: >-
          {{ trigger.json.name }}: um
          {{ trigger.json.time | timestamp_custom('%H:%M') }} gesehen,
          {{ ((trigger.json.best_score | float(0)) * 100) | round(0) | int }} % sicher.
        data:
          image: "{{ catcam }}/arrival.jpg?t={{ trigger.json.time }}"
          clickAction: >-
            {{ catcam ~ ('/arrival.mp4?t=' ~ trigger.json.time if video else '/') }}
          tag: catcam-arrival
          alert_once: true
```

- **The webhook id is a password.** Make one with
  `python3 -c 'import secrets; print("catcam-" + secrets.token_urlsafe(24))'` and keep it out of git.
- **The phone loads the picture itself,** so `catcam_base_url` must be an address it can reach, never `localhost`.
- **The 0.45 keeps false alarms off the phone** while the visit log still counts them. For one bad spot, use *Not a cat* or
  the score slider on that camera's page instead.
- **The app's `minimal` build has no push service.** Set *Persistent connection* to *Always*. A message sent while the app is
  not connected is lost, so repeat it a minute apart with the same `tag` and `continue_on_error: true`.

### More that works

| You want | How |
| --- | --- |
| "It stayed 4 minutes" | Let `left` through too. Its `arrived` names the message to update |
| A summary in the evening | Collect the arrival times in an `input_text`, send them with a time trigger, clear it at midnight |
| Several cameras | One webhook trigger with an `id` per camera, and that `id` in the `tag` |
| Visits per day as a graph | A counter per arrival and a template sensor with `state_class: total_increasing` |

### An alert when the camera fails

Poll `/healthz` with the `rest` integration every 30 s and make `ok` a binary sensor. *Off* means that ObservANT answers but
has no picture, and *unavailable* that it does not answer. This sensor keeps the reason:

```yaml
sensor:
  - name: ObservANT Problem
    unique_id: catcam_problem
    icon: mdi:camera-off
    value_template: "{{ value_json.problem or 'ok' }}"
```

Alert after five minutes, so a restart stays quiet. Values that may be `null`, such as `last_seen` before the first cat,
need an `availability` template (`{{ value_json.detection.last_seen is number }}`). Returning `none` logs an error on
every poll.
