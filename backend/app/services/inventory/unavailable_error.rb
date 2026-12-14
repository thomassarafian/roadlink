module Inventory
  # The inventory owner could not be reached (timeout, 5xx, open circuit…).
  class UnavailableError < Error; end
end
