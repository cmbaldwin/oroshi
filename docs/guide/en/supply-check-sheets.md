# Receiving check sheets

Create the "Supply receiving check sheet" PDF used when raw material arrives. For one prefecture and reception time, it lists each supplier's quantities for the day next to boxes for the sensory check, temperature, salinity and final judgement. Print it at the receiving dock and keep it as your inspection record.

[![▶ Video: Printing a receiving check sheet](../assets/oroshi-guide/posters/supply-check-sheets.en.webp)](../assets/oroshi-guide/videos/supply-check-sheets.en.mp4)

- **Where:** Navbar › **Supplies** › click a date › organization and reception-time button › **Reception list** (or **B4**) in the right column
- **Who can use it:** Anyone who can open the supply entry sheet ([Roles and permissions](roles.md))
- **Set up first:** [Supplier organizations and suppliers](suppliers.md) (short names, free-entry setting) · the day's [supplies](supplies.md)

## Screen layout

The check sheet links sit at the top of the right total column of the [supply entry sheet](supplies.md) grid.

| What you see | What it does |
|---|---|
| "prefecture・time qualifier" badge with **Reception list** | Opens the check sheet for that prefecture and reception time on **A4** portrait in a new tab. |
| **B4** | Opens the same check sheet on **B4** (JIS) paper. |

The total column only appears on wide screens (such as a computer). On a tablet or phone, turn the screen sideways or use a computer.

## How to print a check sheet

1. Click **Supplies** in the navbar and click the receiving date. The supply entry sheet opens.
2. Click an organization and reception-time button (for example **坂越 午前 (兵庫県)**). The entry grid opens.
3. If needed, enter the day's quantities first; the sheet prints the quantities saved at the moment you open it.
4. Click **Reception list** in the right column (or **B4** for B4 paper). The PDF opens in a new tab.
5. Print it from the browser or download it. The file is named "Supply check sheet YYYY-MM-DD.pdf" (供給チェック表 in Japanese).

> [!NOTE]
> The sheet covers the whole prefecture of the organization you picked, so suppliers of other organizations in the same prefecture appear on it too. Only the reception time of the button you picked is included.

## What the sheet contains

| Part | Contents |
|---|---|
| Heading | "Supply receiving check sheet", the date, the region (prefecture) and time qualifier |
| One block per organization | Organizations that supplied that day (those with more suppliers first), plus organizations with "Free Entry in Supply Checklist" turned on. Shows the organization's region/sea area. |
| Supplier rows | Active suppliers in supplier-number order: number, "Short Name (for checklist)" (or the company name if no short name is set), and the quantities per variation (one figure per entry box). |
| Organization totals | For organizations with two or more suppliers, the total quantity per variation. |
| Boxes to fill in | Sea area, supplier, sensory check, temperature (℃), salinity (%), final judgement, time and signature. Judgement is "Acceptable" or "Not acceptable". |
| Acceptance criteria | Sensory check: no visible abnormalities and no off odors. Product temp 0–20℃ · pH 6.0–8.0 · salinity 0.5% or higher. The final judgement, and checking the tag that shows harvest area, shucked quantity and supplier name or record number. |
| Recording frequency and remarks | Record every delivery by sea area and supplier; how to use the remarks column (for example, the reason and action taken when the final judgement is ×). |
| Sign-off boxes | Date, President, QC |

- Suppliers with no supply that day are printed faded, unless their organization uses free entry; free-entry organizations print normally so staff can write in by hand.
- If nothing was supplied at the chosen reception time that day, the sheet says "No supply for this day".
- Without a paper choice the sheet is A4 portrait.

## Tips and gotchas

- **I corrected a quantity but the sheet is old.** The PDF is built when you open it. After correcting, click **Reception list** again.
- **A supplier is missing.** Check in [Supplier organizations and suppliers](suppliers.md) that the supplier is displayed ("Display supplier" on) and that the organization has the right prefecture.
- **Names are too long.** Set the supplier's "Short Name (for checklist)"; the sheet uses it.
- **An organization should always appear for hand-written records.** Turn on "Free Entry in Supply Checklist" for the organization. Its block then appears even on days with no supply entered.

## Related pages

- [Recording supplies](supplies.md)
- [Supplier organizations and suppliers](suppliers.md)
- [Documents (PDF) reference](documents.md)
