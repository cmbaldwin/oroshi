// Dates in the app's time zone (Asia/Tokyo), as YYYY-MM-DD.
export function tokyoDate(offsetDays = 0) {
  const d = new Date(Date.now() + offsetDays * 86400000);
  return new Intl.DateTimeFormat("en-CA", { timeZone: "Asia/Tokyo" }).format(d);
}
