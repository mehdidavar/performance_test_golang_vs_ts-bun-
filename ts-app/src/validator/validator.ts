export const ValidStatuses = [
  "New",
  "Contacted",
  "Qualified",
  "Negotiating",
  "Closed",
  "Lost",
];

export const ValidSources = [
  "Website",
  "Referral",
  "Walk-in",
  "Phone",
  "Email",
  "Social Media",
];

export const ValidDealStatuses = [
  "Pending",
  "Approved",
  "Completed",
  "Cancelled",
  "In Progress",
];

const emailRegex = /^[a-zA-Z0-9._%+\-]+@[a-zA-Z0-9.\-]+\.[a-zA-Z]{2,}$/;
const phoneRegex = /^[\+]?[0-9\s\-\(\)]{10,}$/;
const uuidRegex =
  /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

export function isValidEmail(email: string): boolean {
  if (!email) return false;
  return emailRegex.test(email.trim());
}

export function isValidPhone(phone: string): boolean {
  if (!phone) return false;
  return phoneRegex.test(phone.trim());
}

export function isValidUUID(id: string): boolean {
  if (!id) return false;
  return uuidRegex.test(id);
}

export function isValidStatus(status: string, validList: string[]): boolean {
  if (!status) return false;
  return validList.some((v) => v.toLowerCase() === status.toLowerCase());
}

