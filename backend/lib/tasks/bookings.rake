namespace :bookings do
  desc "Expire unpaid bookings whose hold has elapsed (run by a Kubernetes CronJob)"
  task expire_stale: :environment do
    count = ExpireStaleBookingsJob.perform_now
    puts "Expired #{count} booking(s)"
  end
end
