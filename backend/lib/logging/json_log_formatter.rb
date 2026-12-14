# One JSON object per line: easy to ship to Loki / Datadog / ELK from Kubernetes.
class JsonLogFormatter < ::Logger::Formatter
  def call(severity, time, _progname, message)
    payload = message.is_a?(Hash) ? message : { message: message.to_s.strip }
    { time: time.utc.iso8601(3), level: severity }.merge(payload).to_json << "\n"
  end
end
