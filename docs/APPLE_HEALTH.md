# Apple Health through Shortcuts

Open Walkpad does not write to HealthKit. macOS apps cannot save Health samples directly. A finished walk can be handed to a Shortcut you install, and that Shortcut can log the walk in Apple Health.

Apple Health sync stays off until you turn it on in Settings.

## Set up the Shortcut

1. Open the Shortcuts app on this Mac.
2. Create a shortcut named **Open Walkpad Health**.
3. Add **Receive** input from the shortcut input. Open Walkpad passes one line of text:

```text
steps=240; miles=0.12; duration_sec=60; calories=8
```

4. Add actions that read those values and log them. A practical setup is:
   - **Log Health Sample** for Steps, using the `steps` value.
   - **Log Health Sample** for Walking + Running Distance, using the `miles` value.
   - Optionally log Active Energy from `calories`.
5. Allow the Shortcut to write those Health samples when Shortcuts asks.
6. In Open Walkpad Settings, turn on **Apple Health sync**.

The next Stop that saves a walk runs that Shortcut. If the Shortcut is missing or fails, the walk stays saved on this Mac and Settings shows the error.

## What this does not do

- It does not link a HealthKit entitlement.
- It does not send walks unless Apple Health sync is on.
- It does not claim that every pad reports the same step count. Only Greg's DeerRun pad is verified, and step totals still need his check on the pad.
