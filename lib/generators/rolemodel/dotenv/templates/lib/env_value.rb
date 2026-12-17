# frozen_string_literal: true

# Reads typed settings from ENV. A blank value counts as unset. When it is unset, the
# default comes from the first of these that applies: a key named for the current
# environment, `local:` in development and test, the block, then `default:`.
#
#   EnvValue.string('DEFAULT_URL') { 'http://localhost:3000' }
#   EnvValue.string('API_CLIENT_ID', local: 'dev-client-id')
#   EnvValue.quoted_string('POSTGRES_PASSWORD') # for ERB in a YAML file
#   EnvValue.string!('FROM') # raises KeyError when unset, ArgumentError when blank
#   EnvValue.integer!('WEB_CONCURRENCY') # each reader has a bang version that requires the key
#   EnvValue.url('DEFAULT_URL') # raises ArgumentError without a scheme and host
#   EnvValue.string('ENCRYPTION_KEY', default: 'dev-key', production: nil)
#   EnvValue.array('REPORT_EMAILS', default: %w[someone@example.com])
#   EnvValue.boolean('FEATURE_ON', default: true)
#   EnvValue.integer('WEB_CONCURRENCY', default: 2) # raises ArgumentError unless a whole number
module EnvValue
  ENVIRONMENTS = %i[development test staging production local default].freeze
  TRUE_WORDS = %w[true t 1 yes y on enabled].freeze
  FALSE_WORDS = %w[false f 0 no n off disabled].freeze

  module_function

  def string(key, **defaults, &)
    read(key) || fallback(defaults, &)
  end

  # The value in double quotes, for ERB in a YAML file such as config/database.yml. YAML then
  # reads `01234` or `abc #def` as typed. nil when unset, which YAML reads as no value.
  def quoted_string(key, **defaults, &)
    string(key, **defaults, &)&.to_json
  end

  def url(key, **defaults, &)
    value = string(key, **defaults, &)
    value && parse_url(key, value)
  end

  def array(key, **defaults, &)
    value = read(key)
    value ? split(value) : fallback(defaults, &) || []
  end

  def boolean(key, **defaults, &)
    value = read(key)
    value ? parse_boolean(key, value) : fallback(defaults, &) || false
  end

  def integer(key, **defaults, &)
    value = read(key)
    value ? parse_integer(key, value) : fallback(defaults, &)
  end

  # Each bang method reads a key that must be set. It raises KeyError when the key is
  # missing and ArgumentError when the value is blank, then reads the value as the
  # method without the bang does.
  def string!(key)
    ENV.fetch(key).presence || raise(ArgumentError, "#{key} is blank")
  end

  def quoted_string!(key) = string!(key).to_json
  def url!(key) = parse_url(key, string!(key))
  def boolean!(key) = parse_boolean(key, string!(key))
  def integer!(key) = parse_integer(key, string!(key))

  def array!(key)
    split(string!(key)).presence || raise(ArgumentError, "#{key} has no items")
  end

  def parse_url(key, value)
    return value if URI.parse(value).then { it.scheme && it.host }

    raise ArgumentError, "#{key} must be a full URL, like https://example.com, not #{value.inspect}"
  end

  def split(value)
    value.split(',').map(&:strip).compact_blank
  end

  def parse_boolean(key, value)
    return true if TRUE_WORDS.include?(value.downcase)
    return false if FALSE_WORDS.include?(value.downcase)

    raise ArgumentError, "#{key} must be one of #{(TRUE_WORDS + FALSE_WORDS).join(', ')}, not #{value.downcase.inspect}"
  end

  def parse_integer(key, value)
    Integer(value.strip, 10, exception: false) ||
      raise(ArgumentError, "#{key} must be a whole number, not #{value.inspect}")
  end

  def read(key)
    ENV.fetch(key, nil).presence
  end

  def fallback(defaults)
    unknown = defaults.keys - ENVIRONMENTS
    raise ArgumentError, "unknown environment: #{unknown.join(', ')}" if unknown.any?

    environment = Rails.env.to_sym
    if defaults.key?(environment) then defaults[environment]
    elsif Rails.env.local? && defaults.key?(:local) then defaults[:local]
    elsif block_given? then yield
    else defaults[:default]
    end
  end
  private_class_method :read, :fallback, :parse_url, :split, :parse_boolean, :parse_integer
end
