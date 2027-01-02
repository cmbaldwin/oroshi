# frozen_string_literal: true

json.array!(@holidays)

json.array!(@orders_by_date) do |date, count|
  json.start date
  json.title count.to_s
  json.className 'cal-count'
  json.url oroshi_orders_path(date: date)
end
