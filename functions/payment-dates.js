// UTC-midnight numbers represent calendar dates in the device's time zone,
// not actual charge timestamps. This matches Flutter's nextPaymentOnOrAfter.
export function nextPaymentDay(anchorDay, billingCycle, todayDay) {
  if (!['weekly', 'monthly', 'yearly'].includes(billingCycle)) return null;
  if (anchorDay >= todayDay) return anchorDay;

  const anchor = new Date(anchorDay);
  const today = new Date(todayDay);
  const year = today.getUTCFullYear();
  const month = today.getUTCMonth();

  function occurrence(targetYear, targetMonth) {
    const lastDay = new Date(Date.UTC(targetYear, targetMonth + 1, 0)).getUTCDate();
    return Date.UTC(targetYear, targetMonth, Math.min(anchor.getUTCDate(), lastDay));
  }

  switch (billingCycle) {
    case 'weekly': {
      const week = 7 * 86400000;
      return anchorDay + Math.ceil((todayDay - anchorDay) / week) * week;
    }
    case 'monthly': {
      const payment = occurrence(year, month);
      return payment < todayDay ? occurrence(year, month + 1) : payment;
    }
    case 'yearly': {
      const payment = occurrence(year, anchor.getUTCMonth());
      return payment < todayDay ? occurrence(year + 1, anchor.getUTCMonth()) : payment;
    }
  }
}
