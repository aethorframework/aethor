# frozen_string_literal: true

# Containers as +compose ps --format json+ prints them, for the specs of the status table.
module ComposeJson
  module_function

  # @param service [String]
  # @param status [String] the text of the Status field
  # @param fields [Hash] fields that replace or add to the defaults
  # @return [Hash] one container, running unless +fields+ say otherwise
  def container(service, status, **fields)
    {
      "Name" => "sample-#{service}-1",
      "Service" => service,
      "Image" => "image-#{service}",
      "Command" => "\"/#{service}.sh\"",
      "RunningFor" => "11 minutes ago",
      "Status" => status,
      "State" => "running",
    }.merge(fields)
  end

  # @return [Array<Hash>] a service that publishes nothing and one that publishes 80 and 443 on IPv4 and IPv6
  def stack
    both = [80, 443].product(%w[0.0.0.0 ::]).map { |port, url| publisher(url, port, port) }
    [
      container("cart", "Up 11 minutes (healthy)", "Health" => "healthy", "Publishers" => [publisher("", 3000, 0)]),
      container("traefik", "Up 11 minutes", "Publishers" => both),
    ]
  end

  # @return [Hash] one entry of a container's Publishers
  def publisher(url, target, published)
    { "URL" => url, "TargetPort" => target, "PublishedPort" => published, "Protocol" => "tcp" }
  end
end
