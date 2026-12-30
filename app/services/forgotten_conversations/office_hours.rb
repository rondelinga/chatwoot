class ForgottenConversations::OfficeHours
  pattr_initialize [:inbox!]

  def closed?
    inbox.out_of_office?
  end

  # Time outside working hours does not count as waiting, so the clock starts at the last opening.
  # Days open around the clock follow each other without a break. Returns nil when the inbox never closes.
  def opened_at
    return unless inbox.working_hours_enabled?

    today = local_now.to_date
    return opening_on(today) unless open_all_day?(today)

    last_day_with_break = (1..6).map { |days| today - days }.find { |date| !open_all_day?(date) }
    opening_on(last_day_with_break + 1) if last_day_with_break
  end

  def next_opening_at
    (0..7).filter_map { |days| opening_on(local_now.to_date + days) }.find { |opening| opening > local_now }
  end

  private

  def open_all_day?(date)
    schedule[date.wday]&.open_all_day?
  end

  def opening_on(date)
    working_hour = schedule[date.wday]
    return if working_hour.nil? || working_hour.closed_all_day?

    date.in_time_zone(inbox.timezone).change(hour: working_hour.open_hour, min: working_hour.open_minutes)
  end

  def schedule
    @schedule ||= inbox.working_hours.index_by(&:day_of_week)
  end

  def local_now
    @local_now ||= Time.current.in_time_zone(inbox.timezone)
  end
end
