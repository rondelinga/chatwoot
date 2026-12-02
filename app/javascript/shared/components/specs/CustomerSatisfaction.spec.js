import { flushPromises, mount } from '@vue/test-utils';
import { createStore } from 'vuex';
import CustomerSatisfaction from '../CustomerSatisfaction.vue';
import LikeDislikeRating from '../LikeDislikeRating.vue';
import StarRating from '../StarRating.vue';

const submittedValues = (rating, feedbackMessage = '') => ({
  csat_survey_response: { rating, feedback_message: feedbackMessage },
});

describe('CustomerSatisfaction', () => {
  let dispatch;

  const mountComponent = props => {
    const store = createStore({
      modules: {
        appConfig: {
          namespaced: true,
          getters: { getWidgetColor: () => '#1f93ff' },
        },
      },
    });
    dispatch = vi.spyOn(store, 'dispatch').mockResolvedValue();
    return mount(CustomerSatisfaction, {
      props: { messageId: 10, ...props },
      global: {
        plugins: [store],
        stubs: { FluentIcon: true },
        directives: { dompurifyHtml: {} },
      },
    });
  };

  const mountSurvey = (updateMessage, props = {}) => {
    const store = createStore({
      modules: {
        appConfig: {
          namespaced: true,
          getters: { getWidgetColor: () => '#1f93ff' },
        },
        message: {
          namespaced: true,
          actions: { update: updateMessage },
        },
      },
    });
    return mount(CustomerSatisfaction, {
      props: { messageId: 1, ...props },
      global: {
        plugins: [store],
        directives: {
          dompurifyHtml: (element, binding) => {
            element.textContent = binding.value;
          },
        },
      },
    });
  };

  const selectFirstRating = async wrapper => {
    await wrapper.find('.emoji-button').trigger('click');
    await flushPromises();
  };

  it('renders the star input for the star display type', () => {
    const wrapper = mountComponent({ displayType: 'star' });

    expect(wrapper.findComponent(StarRating).exists()).toBe(true);
    expect(wrapper.findComponent(LikeDislikeRating).exists()).toBe(false);
  });

  describe('like/dislike display type', () => {
    it('submits the rating when the contact clicks dislike', async () => {
      const wrapper = mountComponent({ displayType: 'like_dislike' });

      expect(wrapper.find('form').exists()).toBe(false);

      await wrapper
        .findComponent(LikeDislikeRating)
        .vm.$emit('selectRating', 1);

      expect(dispatch).toHaveBeenCalledWith('message/update', {
        submittedValues: submittedValues(1),
        messageId: 10,
      });
      expect(wrapper.find('input').attributes('placeholder')).toBe(
        'CSAT.DISLIKE_PLACEHOLDER'
      );
    });

    it('keeps the rating editable after feedback was submitted', async () => {
      const wrapper = mountComponent({
        displayType: 'like_dislike',
        message: 'Rate us',
        messageContentAttributes: submittedValues(1, 'too slow'),
      });

      await wrapper.vm.$nextTick();

      expect(wrapper.vm.title).toBe('Rate us');
      expect(wrapper.find('form').exists()).toBe(true);

      await wrapper
        .findComponent(LikeDislikeRating)
        .vm.$emit('selectRating', 5);

      expect(dispatch).toHaveBeenCalledWith('message/update', {
        submittedValues: submittedValues(5),
        messageId: 10,
      });
    });

    it('shows the change rating hint when the survey allows updates', () => {
      const wrapper = mountComponent({
        displayType: 'like_dislike',
        allowUpdate: true,
      });

      expect(wrapper.text()).toContain('CSAT.CHANGE_RATING_HINT');
    });
  });

  it('shows the expired message and locks the survey when the rating is rejected as expired', async () => {
    const updateMessage = vi.fn().mockRejectedValue({
      response: { status: 422, data: { error_code: 'csat_survey_expired' } },
    });
    const wrapper = mountSurvey(updateMessage);

    await selectFirstRating(wrapper);

    expect(wrapper.find('h6').text()).toContain('CSAT.EXPIRED_TITLE');
    expect(wrapper.find('.feedback-form').exists()).toBe(false);
    expect(wrapper.find('.emoji-button.selected').exists()).toBe(false);

    await selectFirstRating(wrapper);
    expect(updateMessage).toHaveBeenCalledTimes(1);
  });

  it('keeps the previously submitted rating when a change is rejected as expired', async () => {
    const updateMessage = vi.fn().mockRejectedValue({
      response: { status: 422, data: { error_code: 'csat_survey_expired' } },
    });
    const wrapper = mountSurvey(updateMessage, {
      messageContentAttributes: { csat_survey_response: { rating: 3 } },
    });

    await selectFirstRating(wrapper);

    expect(wrapper.find('h6').text()).toContain('CSAT.EXPIRED_TITLE');
    expect(wrapper.findAll('.emoji-button')[2].classes()).toContain('selected');
  });

  it('allows a rating retry after an unrelated 422 response', async () => {
    const updateMessage = vi
      .fn()
      .mockRejectedValueOnce({
        response: { status: 422, data: { error: 'Database query canceled' } },
      })
      .mockResolvedValueOnce({});
    const wrapper = mountSurvey(updateMessage);

    await selectFirstRating(wrapper);

    expect(wrapper.find('h6').text()).toContain('CSAT.TITLE');
    expect(wrapper.find('.feedback-form').exists()).toBe(true);

    await selectFirstRating(wrapper);

    expect(updateMessage).toHaveBeenCalledTimes(2);
    expect(wrapper.find('.emoji-button.selected').exists()).toBe(true);
  });
});
