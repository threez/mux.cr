require "http/request"

class HTTP::Request
  # The path params that where captured using the colon placeholders.
  # For example given the path `/users/:user` the path parameter `:user`
  # will be captured as `user`.
  property path_params : Hash(String, String)?

  # The path of the matched route as it was registered with the `Mux::Router`,
  # e.g. `/users/:user` for a request to `/users/42`, or `nil` if no route
  # matched. Handlers in front of the router can read it after `call_next`.
  # In contrast to `path` the number of distinct values is bounded, which makes
  # it suitable as label for metrics, logs and traces.
  property route_pattern : String?

  # access the path parameter by its name or raises `KeyError`
  def path_param(key) : String
    params = @path_params
    raise KeyError.new("no path params set") if params.nil?
    params[key.to_s]
  end

  # access the path parameter by its name, or returns `nil`
  def path_param?(key) : String?
    @path_params.try &.fetch(key.to_s) { nil }
  end
end
