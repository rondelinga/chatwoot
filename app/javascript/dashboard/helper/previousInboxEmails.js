// getRecipients from @chatwoot/utils only knows the current inbox address. Older messages in the
// conversation still name the former addresses of an email inbox, so they are removed from the copies.
export const removePreviousInboxEmails = (recipients, previousEmails = []) => {
  const previous = previousEmails.map(email => email.toLowerCase());
  const isNotPrevious = email => !previous.includes(email.toLowerCase());

  return {
    ...recipients,
    cc: recipients.cc.filter(isNotPrevious),
    bcc: recipients.bcc.filter(isNotPrevious),
  };
};
