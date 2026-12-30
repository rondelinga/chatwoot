import { nextTick } from 'vue';
import { mount } from '@vue/test-utils';
import MessageFormatter from 'shared/helpers/MessageFormatter';
import { vPlainLinks } from '../plainLinks';

const mountContent = (html, isFromCustomer = true) =>
  mount(
    {
      directives: { plainLinks: vPlainLinks },
      props: { html: { type: String, required: true } },
      setup: () => ({ isFromCustomer }),
      template: '<div v-plain-links="isFromCustomer"><p v-html="html" /></div>',
    },
    { props: { html } }
  );

const format = text =>
  `<span class="prose">${new MessageFormatter(text).formattedMessage}</span>`;

describe('vPlainLinks', () => {
  it.each([
    'https://example.com',
    'http://example.com/a_b_c?x=1',
    'www.example.com',
    'example.org',
    'admin@example.com',
  ])('shows %s as plain text', address => {
    const html = format(`See ${address} now`);
    expect(html).toContain('href');

    const wrapper = mountContent(html);
    expect(wrapper.find('[href]').exists()).toBe(false);
    expect(wrapper.text()).toBe(`See ${address} now`);
  });

  it('keeps the visible text and the look of an html link', () => {
    const wrapper = mountContent(
      '<div class="prose"><a href="https://evil.com" style="color: white">Confirm</a></div>'
    );
    const text = wrapper.get('.prose span');

    expect(wrapper.find('a').exists()).toBe(false);
    expect(text.text()).toBe('Confirm');
    expect(text.element.style.color).toBe('white');
  });

  it('processes links rendered later', async () => {
    const wrapper = mountContent('Loading');
    await wrapper.setProps({ html: format('https://example.com') });
    await nextTick();

    expect(wrapper.text()).toBe('https://example.com');
    expect(wrapper.find('[href]').exists()).toBe(false);
  });

  it('keeps the links drawn by the dashboard', () => {
    const wrapper = mountContent(
      `<a href="https://cdn.example.com/file.pdf">Download</a>
       <span data-bubble-name="attachment"><a href="https://maps.google.com">Map</a></span>
       <span data-bubble-name="unsupported"><a href="https://developers.facebook.com">Help</a></span>`
    );

    expect(wrapper.findAll('[href]')).toHaveLength(3);
  });

  it.each(['fallback', 'ig-story'])(
    'disables any address in the %s bubble',
    name => {
      const wrapper = mountContent(
        `<span data-bubble-name="${name}"><a href="${window.location.origin}">x</a></span>`
      );

      expect(wrapper.find('[href]').exists()).toBe(false);
    }
  );

  it('does not trust a dashboard address written by the customer', () => {
    const wrapper = mountContent(format(`${window.location.origin}/logout`));

    expect(wrapper.find('[href]').exists()).toBe(false);
  });

  it('keeps the links of an agent, but not the quotes of the customer', () => {
    const link = '<a href="https://example.com">x</a>';
    const wrapper = mountContent(
      `<div class="prose">${link}<blockquote>${link}</blockquote></div>
       <div data-reply-quote class="prose">${link}</div>
       <div data-bubble-name="email" class="prose">${link}<blockquote>${link}</blockquote></div>`,
      false
    );

    expect(wrapper.findAll('[href]')).toHaveLength(3);
    expect(wrapper.find('[data-reply-quote] [href]').exists()).toBe(false);
    expect(
      wrapper.find('[data-bubble-name="email"] blockquote [href]').exists()
    ).toBe(false);
  });
});
