import { MESSAGE_TYPE } from 'shared/constants/messages';
import { showBadgeOnFavicon, initFaviconSwitcher } from './faviconHelper';

import { EVENT_TYPES } from 'dashboard/routes/dashboard/settings/profile/constants.js';
import GlobalStore from 'dashboard/store';
import AudioNotificationStore from './AudioNotificationStore';
import { AudioNotificationService } from './AudioNotificationService';
import { isConversationMuted } from 'dashboard/composables/useMutedConversations';
import {
  isConversationAssignedToMe,
  isConversationUnassigned,
  isMessageFromCurrentUser,
} from './AudioMessageHelper';
import WindowVisibilityHelper from './WindowVisibilityHelper';

const NOTIFICATION_TIME = 30000;
const DEFAULT_ALERT_TYPE = ['none'];
const CONVERSATION_ASSIGNMENT = 'conversation_assignment';
const BOT_HANDOFF = 'bot_handoff';
const HANDOFF_AND_ASSIGNMENT_ALERT_WINDOW = 10000;

const conversationAssigneeId = conversation =>
  conversation?.meta?.assignee?.id ?? conversation?.assignee_id;

export class DashboardAudioNotificationHelper {
  constructor(store) {
    if (!store) {
      throw new Error('store is required');
    }
    this.store = new AudioNotificationStore(store);
    this.audioService = new AudioNotificationService(() =>
      this.store.getSoundSettings()
    );

    this.notificationConfig = {
      audioAlertType: DEFAULT_ALERT_TYPE,
      alertOnConversationAssignment: false,
      playAlertOnlyWhenHidden: true,
      alertIfUnreadConversationExist: false,
    };

    this.recurringNotificationTimer = null;
    this.handoffAndAssignmentEvents = new Map();
    this.currentUser = null;
  }

  playAudioAlert = conversationId => {
    this.audioService.playNewMessage(conversationId);
  };

  onAssigneeChanged = conversation => {
    if (!this.currentUser) return;

    const assigneeId = conversationAssigneeId(conversation);
    if (!assigneeId || assigneeId !== this.currentUser.id) return;

    if (!this.shouldPlayAlert()) return;

    this.audioService.playNewConversation();
    showBadgeOnFavicon();
    this.playAudioEvery30Seconds();
  };

  onConversationCreated = conversation => {
    if (!this.currentUser) return;
    if (!this.store.hasConversationPermission(this.currentUser)) return;
    if (!this.shouldNotifyOnConversation(conversation)) return;
    if (!this.shouldPlayAlert()) return;

    this.audioService.playNewConversation();
    showBadgeOnFavicon();
    this.playAudioEvery30Seconds();
  };

  set = ({
    currentUser,
    alwaysPlayAudioAlert,
    alertIfUnreadConversationExist,
    alertOnConversationAssignment,
    audioAlertType = DEFAULT_ALERT_TYPE,
  }) => {
    this.notificationConfig = {
      ...this.notificationConfig,
      audioAlertType: audioAlertType.split('+').filter(Boolean),
      alertOnConversationAssignment,
      playAlertOnlyWhenHidden: !alwaysPlayAudioAlert,
      alertIfUnreadConversationExist: alertIfUnreadConversationExist,
    };

    this.currentUser = currentUser;

    initFaviconSwitcher();
    this.clearRecurringTimer();
    this.playAudioEvery30Seconds();
  };

  shouldPlayAlert = () => {
    if (this.notificationConfig.playAlertOnlyWhenHidden) {
      return !WindowVisibilityHelper.isWindowVisible();
    }
    return true;
  };

  executeRecurringNotification = () => {
    const conversationId =
      this.store.firstUnreadUnmutedConversationId(isConversationMuted);
    if (conversationId && this.shouldPlayAlert()) {
      this.audioService.playNewMessage(conversationId);
      showBadgeOnFavicon();
    }
    this.resetRecurringTimer();
  };

  clearRecurringTimer = () => {
    if (this.recurringNotificationTimer) {
      clearTimeout(this.recurringNotificationTimer);
    }
  };

  resetRecurringTimer = () => {
    this.clearRecurringTimer();
    this.recurringNotificationTimer = setTimeout(
      this.executeRecurringNotification,
      NOTIFICATION_TIME
    );
  };

  playAudioEvery30Seconds = () => {
    const {
      audioAlertType,
      alertOnConversationAssignment,
      alertIfUnreadConversationExist,
    } = this.notificationConfig;

    //  Audio alert is disabled dismiss the timer
    if (audioAlertType.includes('none') && !alertOnConversationAssignment) {
      return;
    }

    // If unread conversation flag is disabled, dismiss the timer
    if (!alertIfUnreadConversationExist) return;

    this.resetRecurringTimer();
  };

  matchesAlertEvents = ({ assignedToMe, isUnassigned }) => {
    const { audioAlertType } = this.notificationConfig;
    if (audioAlertType.includes('none')) return false;
    if (audioAlertType.includes('all')) return true;

    const shouldPlayAudio = [];

    if (
      audioAlertType.includes(EVENT_TYPES.ASSIGNED) ||
      audioAlertType.includes('mine')
    ) {
      shouldPlayAudio.push(assignedToMe);
    }
    if (audioAlertType.includes(EVENT_TYPES.UNASSIGNED)) {
      shouldPlayAudio.push(isUnassigned);
    }
    if (audioAlertType.includes(EVENT_TYPES.NOTME)) {
      shouldPlayAudio.push(!isUnassigned && !assignedToMe);
    }

    return shouldPlayAudio.some(Boolean);
  };

  triggerAlert = message => {
    if (!this.store.hasConversationPermission(this.currentUser)) return;
    if (!this.shouldNotifyOnMessage(message)) return;

    this.alertForConversation(message.conversation_id);
  };

  alertForConversation = conversationId => {
    if (WindowVisibilityHelper.isWindowVisible()) {
      const isConversationOpen = this.store.isMessageFromCurrentConversation({
        conversation_id: conversationId,
      });
      if (isConversationOpen) return;
      if (this.notificationConfig.playAlertOnlyWhenHidden) return;
    }

    this.playAudioAlert(conversationId);
    showBadgeOnFavicon();
    this.playAudioEvery30Seconds();
  };

  alertOnceForHandoffAndAssignment = (conversationId, event) => {
    const lastEvent = this.handoffAndAssignmentEvents.get(conversationId);
    this.handoffAndAssignmentEvents.set(conversationId, {
      event,
      at: Date.now(),
    });

    const isPairedWithLastEvent =
      lastEvent &&
      lastEvent.event !== event &&
      Date.now() - lastEvent.at < HANDOFF_AND_ASSIGNMENT_ALERT_WINDOW;
    if (isPairedWithLastEvent) return;

    this.alertForConversation(conversationId);
  };

  onNewNotification = notification => {
    if (notification.notification_type !== CONVERSATION_ASSIGNMENT) return;
    if (!this.notificationConfig.alertOnConversationAssignment) return;

    this.alertOnceForHandoffAndAssignment(
      notification.primary_actor.id,
      CONVERSATION_ASSIGNMENT
    );
  };

  shouldNotifyOnConversation = conversation => {
    const assigneeId = conversationAssigneeId(conversation);
    return this.matchesAlertEvents({
      assignedToMe: assigneeId === this.currentUser.id,
      isUnassigned: !assigneeId,
    });
  };

  shouldNotifyOnMessage = message => {
    return this.matchesAlertEvents({
      assignedToMe: isConversationAssignedToMe(message, this.currentUser.id),
      isUnassigned: isConversationUnassigned(message),
    });
  };

  onConversationBotHandoff = conversation => {
    // Adapt the handoff once to the existing audio-filter contract. Bot IDs
    // must not be treated as human assignees, even when their IDs overlap.
    const handoff = {
      conversation_id: conversation.id,
      conversation: {
        assignee_id:
          conversation.meta?.assignee_type === 'User'
            ? conversation.meta.assignee?.id
            : null,
      },
    };
    if (!this.store.hasConversationPermission(this.currentUser)) return;
    if (!this.shouldNotifyOnMessage(handoff)) return;

    if (!this.notificationConfig.alertOnConversationAssignment) {
      this.alertForConversation(conversation.id);
      return;
    }
    this.alertOnceForHandoffAndAssignment(conversation.id, BOT_HANDOFF);
  };

  onNewMessage = message => {
    // Captain notes are context, not requests for attention. Only the dedicated
    // handoff event alerts agents, regardless of when its explanatory note arrives.
    if (message.private && message.sender?.type === 'captain_assistant') return;

    // If the conversation status is pending, then dismiss the alert
    // This case is common for all audio event types
    if (this.store.isMessageFromPendingConversation(message)) {
      return;
    }

    // If the message is sent by the current user then dismiss the alert
    if (isMessageFromCurrentUser(message, this.currentUser.id)) {
      return;
    }

    // If the message type is not incoming or private, then dismiss the alert
    const { message_type: messageType, private: isPrivate } = message;
    if (messageType !== MESSAGE_TYPE.INCOMING && !isPrivate) {
      return;
    }

    this.triggerAlert(message);
  };
}

export default new DashboardAudioNotificationHelper(GlobalStore);
