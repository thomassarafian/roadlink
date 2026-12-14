require "rails_helper"

RSpec.describe CircuitBreaker do
  subject(:breaker) { described_class.new("test", threshold: 2, cool_off: 30.seconds) }

  it "opens after repeated failures and short-circuits calls" do
    2.times { expect { breaker.call { raise "boom" } }.to raise_error("boom") }

    calls = 0
    expect { breaker.call { calls += 1 } }.to raise_error(CircuitBreaker::OpenError)
    expect(calls).to eq(0)
  end

  it "resets the failure count after a success" do
    expect { breaker.call { raise "boom" } }.to raise_error("boom")
    breaker.call { :ok }
    expect { breaker.call { raise "boom" } }.to raise_error("boom")
    expect(breaker).not_to be_open
  end
end
