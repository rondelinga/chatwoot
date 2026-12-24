import { MESSAGE_EDIT_LIMIT, canEditOutgoingMessage } from '../messageEdit';

const editableMessage = (overrides = {}) => ({
  private: false,
  content: 'hello',
  messageType: 1,
  contentType: 'text',
  contentAttributes: {},
  createdAt: Date.now() / 1000,
  outgoingType: 1,
  textContentType: 'text',
  conversationStatus: 'open',
  ...overrides,
});

describe('canEditOutgoingMessage', () => {
  it('allows a fresh outgoing message in an open conversation', () => {
    expect(canEditOutgoingMessage(editableMessage())).toBe(true);
  });

  it('hides editing after the conversation is resolved', () => {
    expect(
      canEditOutgoingMessage(
        editableMessage({ conversationStatus: 'resolved' })
      )
    ).toBe(false);
  });

  it('hides editing once the message reached the edit limit', () => {
    expect(
      canEditOutgoingMessage(
        editableMessage({
          contentAttributes: { editCount: MESSAGE_EDIT_LIMIT },
        })
      )
    ).toBe(false);
  });

  it('still allows the second edit', () => {
    expect(
      canEditOutgoingMessage(
        editableMessage({ contentAttributes: { editCount: 1 } })
      )
    ).toBe(true);
  });

  it('hides editing after the 5 minute window', () => {
    expect(
      canEditOutgoingMessage(
        editableMessage({ createdAt: Date.now() / 1000 - 5 * 60 })
      )
    ).toBe(false);
  });
});
