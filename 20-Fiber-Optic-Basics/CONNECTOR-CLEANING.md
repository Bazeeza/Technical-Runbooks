# Connector Inspection and Cleaning

[![Français](https://img.shields.io/badge/Langue-Français-3fe0a0?style=for-the-badge)](CONNECTOR-CLEANING.fr.md)
[![English](https://img.shields.io/badge/Language-English-2b9dff?style=for-the-badge)](CONNECTOR-CLEANING.md)

![Level](https://img.shields.io/badge/Level-Beginner%E2%80%93Intermediate-2b9dff?style=flat-square)
![Time](https://img.shields.io/badge/Time-5%20min%20per%20connector-2b9dff?style=flat-square)
![Platform](https://img.shields.io/badge/Platform-Fiber%20LC%20%7C%20SC-1BA0D7?style=flat-square)
![Reviewed](https://img.shields.io/badge/Last%20reviewed-2026--12-555?style=flat-square)

| Element | Content |
|---|---|
| **Referent** | The end face of a fiber connector: what is seen in the microscope, and what to do about it. |
| **Sender** | **bazeeza** |
| **Message** | Recognize what is on the end face, choose the right tool for a cord or a port, clean without making it worse, and know when to replace the connector or leave it alone. |
| **Receiver** | Field technicians, telecommunication students. |
| **Channel** | GitHub repository `Bazeeza/Technical-Runbooks` |
| **Code** | English, technical writing · fiber microscope, cassette and one-click cleaners, lint-free wipes and swabs, 99% isopropyl alcohol |
| **Reference** | [Cisco: Inspection and cleaning procedures for fiber-optic connections](https://www.cisco.com/c/en/us/support/docs/optical/synchronous-digital-hierarchy-sdh/51834-cleanfiber2.html) · [FOA: Cleaning](https://www.thefoa.org/tech/ref/termination/cleaning.html) · [FOA: Inspection with a microscope](https://www.thefoa.org/tech/ref/testing/test/scope.html) · [Fluke Networks: Key changes to IEC 61300-3-35](https://www.flukenetworks.com/blog/cabling-chronicles/easier-fiber-end-face-inspection) |

---

> [!NOTE]
> **Key points**
>
> - Turn the laser off and prove that the fiber is dark before you bring a microscope to it.
> - Dry clean first, with a clean part of the tool each time. Alcohol comes last, and is always followed by a dry pass.
> - A swab, a wipe or a piece of cassette tape is used once.
> - Never clean a port that you cannot inspect: you may push the dirt onto the core.
> - Dirt comes off, damage does not. A mark that is still at the same place after several cleanings is a defect to judge, not dirt to scrub.

## Objective

Step 3 of the runbook gives the rule: inspect, clean, inspect again, connect. This guide gives the details that make the difference in front of a panel: what the marks in the microscope are, which tool goes with a cord and which with a port, and when to stop cleaning.

Back to the main runbook: [20 Fiber Optic Basics](README.md).

## Prerequisites

- [ ] The change window, if the link is in service
- [ ] A power meter, to prove that the fiber is dark
- [ ] A fiber microscope of 200x or more (the minimum Cisco gives), with an infrared filter, and a probe tip for ports
- [ ] Cleaners of the right ferrule size: 1.25 mm for LC, 2.5 mm for SC and ST
- [ ] 99% isopropyl alcohol, lint-free wipes and swabs, and a closed container for the caps

---

## Step 1 — Make the fiber safe

> [!WARNING]
> A microscope concentrates the light into the eye. Shut the port down or remove the transceiver at **both** ends, then check with the power meter that no light arrives. A video probe, which shows the image on a screen, removes the risk of looking into the fiber.

## Step 2 — Identify what you see

The end face has three visible parts: the **core** in the centre (9, 50 or 62.5 µm), where the light travels; the **cladding** around it, up to 125 µm; then the **ferrule**, the ceramic that holds the fiber.

| What you see | Probable origin | What to do |
|---|---|---|
| Scattered small dots | Dust | Dry clean |
| Smears or a film | Skin oil, or vapour condensed from the air | Dry clean, then wet clean if it stays |
| Droplets or rings | Liquid, often alcohol that was not dried | Dry clean |
| A powdery deposit | Water or solvent that evaporated | Wet clean, followed at once by a dry pass |
| A thin straight line that never moves | Scratch | Cleaning does not remove it: see step 5 |
| A dark area with a sharp edge | Chip or pit in the glass | Replace the connector or the cord if it reaches the core |

## Step 3 — Clean a patch cord connector

1. **Cassette cleaner:** open a fresh section of tape, press the ferrule lightly and pull it **once** along the slot. Turn the connector a quarter turn and repeat in the second slot. Do not scrub, and do not pass twice over the same place.
2. **Lint-free wipe**, without a cassette: fold it into a square of 4 to 8 layers and move the ferrule lightly in a figure 8.
3. **Inspect.** If dirt remains, repeat the dry cleaning once, on a clean section.
4. **Wet clean** only if the dirt is still there: one drop of 99% isopropyl alcohol on a wipe, pass the connector from the wet part to the dry part, then finish with a new dry wipe or the cassette.
5. **Inspect**, then connect at once.

For an angled **APC** connector (green), hold the ferrule so that its face lies flat on the cleaning surface, and leave out the quarter turn.

**Expected result:** nothing left on the core, and nothing loose on the cladding or the ferrule.

## Step 4 — Clean a port or a panel adapter

The connector at the back of a panel, or inside a transceiver, is reached through the opening:

1. **Inspect with the port probe.** If you have no probe, do not clean: escalate.
2. If the image never becomes sharp on the cladding, the device may contain a lens. Do not clean it.
3. Use a **one-click cleaner** of the right size: insert it straight, push until the click, remove it.
4. Without a one-click cleaner, use a **dry lint-free swab**: insert it gently, turn it several times in the **same** direction, throw it away.
5. **Inspect again** before you connect.

Do not put alcohol in a port or a transceiver: Cisco does not recommend wet cleaning there, because it can damage the equipment. For the same reason, leave a port alone when it is clean on the core: cleaning it anyway adds a risk for no gain.

**Expected result:** a clean image through the port, then a better Rx value ([optical readings](OPTICAL-READINGS.md)).

## Step 5 — Clean, replace or accept

```mermaid
flowchart TD
    A["Mark on the end face"] --> B{"Gone after dry, dry again,<br/>then wet and dry?"}
    B -->|Yes| OK["Connect at once"]
    B -->|"No, same place each time"| C{"On the core?"}
    C -->|Yes| R["Replace the cord<br/>or the connector"]
    C -->|"No, outside the core"| D{"Loss measured and<br/>below the budget?"}
    D -->|Yes| N["Accept, and record it"]
    D -->|No| R
```

The standard for this judgement is **IEC 61300-3-35**. It divides the end face into zones and is strictest on the core. Its 2022 edition, as summarized by Fluke Networks, changes two things in the field:

- The adhesive and ferrule zones no longer decide a pass or a fail, but loose particles there must still be cleaned off, because they can move to the core.
- A connector that fails the inspection may still be used if its insertion loss and return loss are measured and good.

Inspection instruments with an automatic pass or fail apply the limits of the standard for you. Without one, the diagram above is a cautious working rule, not the text of the standard.

---

## Verification

- [ ] Both sides of every connection were inspected **after** the last cleaning
- [ ] The Rx power is the same or better than before, at both ends
- [ ] Used wipes and swabs are thrown away, and the open ports have their caps
- [ ] The ticket names the connectors cleaned, replaced or accepted with a defect

## Troubleshooting

| Symptom | Likely cause | Fix |
|---|---|---|
| The connector is dirtier after cleaning | Reused tape, wipe or swab, or a dirty tool tip | New section or new swab; clean the tip of the microscope |
| Rings or a haze after a wet cleaning | Alcohol left to dry, or old alcohol that absorbed water from the air | Dry clean at once; open a new container |
| The connector is dirty again after one connection | The other side of the connection is dirty | Clean and inspect **both** sides before connecting |
| Worse Rx after the work | A cord not fully inserted, or the fibers swapped | Push until the click; check the [polarity](README.md#step-4--check-polarity) |

## Rollback

Cleaning cannot be undone, which is why an inspection comes before it. If a cord gives a worse result after the work, put a known good cord in its place and keep the old one, labelled, for a second inspection.

---

<sub>Written by bazeeza · Found an error? <a href="https://github.com/Bazeeza/Technical-Runbooks/issues/new?template=runbook-error.yml">Report it here</a>.</sub>

[← Back to runbook 20: Fiber Optic Basics](README.md) · [Optical readings on the switch](OPTICAL-READINGS.md) · [Contents](../README.md#runbooks)
