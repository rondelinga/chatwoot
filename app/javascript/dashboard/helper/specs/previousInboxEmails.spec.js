import { removePreviousInboxEmails } from '../previousInboxEmails';

const recipients = {
  to: ['customer@example.com'],
  cc: ['Carlos@Example.com', 'colleague@example.com'],
  bcc: ['carlos@example.com', 'audit@example.com'],
};

describe('removePreviousInboxEmails', () => {
  describe('with former inbox addresses', () => {
    const result = removePreviousInboxEmails(recipients, [
      'carlos@example.com',
    ]);

    it('removes them from the copies', () => {
      expect(result.cc).toEqual(['colleague@example.com']);
    });

    it('removes them from the blind copies', () => {
      expect(result.bcc).toEqual(['audit@example.com']);
    });

    it('keeps the main recipients', () => {
      expect(result.to).toEqual(['customer@example.com']);
    });
  });

  describe('without former inbox addresses', () => {
    it('keeps the copies', () => {
      expect(removePreviousInboxEmails(recipients).cc).toEqual(recipients.cc);
    });
  });
});
