require "./spec_helper"

class Foo
  include HTTP::Handler

  def call(context)
    context.response.content_type = "text/plain"
    context.response.print "Hello foo!"
  end
end

class PatternRecorder
  include HTTP::Handler

  getter patterns = [] of String?

  def call(context)
    call_next(context)
  ensure
    patterns << context.request.route_pattern
  end
end

describe Mux do
  it "returns not found with no handler" do
    mux = Mux::Router.new

    body = test_request(mux, "GET", "/")
    body.should eq "HTTP/1.1 404 Not Found\r\n" +
                   "Content-Type: text/plain\r\n" +
                   "Content-Length: 14\r\n" +
                   "\r\n" +
                   "404 Not Found\n"
  end

  it "can add a handler class" do
    mux = Mux::Router.new
    mux.add_handler("/foo", Foo.new)

    body = test_request(mux, "GET", "/foo")
    body.should eq "HTTP/1.1 200 OK\r\n" +
                   "Content-Type: text/plain\r\n" +
                   "Content-Length: 10\r\n" +
                   "\r\n" +
                   "Hello foo!"
  end

  it "can handle procs with parameters" do
    mux = Mux::Router.new
    mux.add_handler("/foo/:id") do |context|
      context.response.content_type = "text/plain"
      context.response.print "Hello bar, got #{context.request.path} .. #{context.request.path_param(:id)}!"

      context.request.path_param(:id).should eq "123"
      context.request.path_param?(:foo).should be_nil
    end

    body = test_request(mux, "GET", "/foo/123")
    body.should eq "HTTP/1.1 200 OK\r\n" +
                   "Content-Type: text/plain\r\n" +
                   "Content-Length: 31\r\n" +
                   "\r\n" +
                   "Hello bar, got /foo/123 .. 123!"
  end

  it "can handle method restrictions" do
    mux = Mux::Router.new
    mux.post "/" do |context|
      context.response.print "Hello"
    end

    # not working
    body = test_request(mux, "GET", "/")
    body.should eq "HTTP/1.1 404 Not Found\r\n" +
                   "Content-Type: text/plain\r\n" +
                   "Content-Length: 14\r\n" +
                   "\r\n" +
                   "404 Not Found\n"

    #  working
    body = test_request(mux, "POST", "/")
    body.should eq "HTTP/1.1 200 OK\r\n" +
                   "Content-Length: 5\r\n" +
                   "\r\n" +
                   "Hello"
  end

  it "does not let the path complete the method" do
    mux = Mux::Router.new
    mux.get "/admin/users" do |context|
      context.response.print "secret"
    end
    mux.options "*" do |context|
      context.response.print "options"
    end

    # `GE t/admin/users HTTP/1.1` is not `GET /admin/users`
    test_request(mux, "GE", "t/admin/users").should start_with("HTTP/1.1 404")
    test_request(mux, "GET", "/admin/users").should contain("secret")
    test_request(mux, "OPTIONS", "*").should contain("options")
  end

  describe "HTTP::Request#route_pattern" do
    it "is the registered path of the matched route" do
      mux = Mux::Router.new
      mux.get("/users/:id") { |context| context.response.print context.request.route_pattern }
      mux.get("/users/me") { |context| context.response.print context.request.route_pattern }
      mux.add_handler("/files/*path") { |context| context.response.print context.request.route_pattern }

      test_request(mux, "GET", "/users/42").should end_with("\r\n\r\n/users/:id")
      test_request(mux, "GET", "/users/42/").should end_with("\r\n\r\n/users/:id")
      test_request(mux, "GET", "/users/me").should end_with("\r\n\r\n/users/me")
      test_request(mux, "PUT", "/files/a/b").should end_with("\r\n\r\n/files/*path")
    end

    it "is available to a handler in front of the router" do
      mux = Mux::Router.new
      mux.post("/foo/:id", Foo.new)
      mux.get("/raise/:id") { |_| raise "boom" }
      recorder = PatternRecorder.new
      recorder.next = mux

      test_request(recorder, "POST", "/foo/1")
      test_request(recorder, "GET", "/foo/1") # other method
      test_request(recorder, "GET", "/unknown")
      expect_raises(Exception, "boom") { test_request(recorder, "GET", "/raise/1") }

      recorder.patterns.should eq ["/foo/:id", nil, nil, "/raise/:id"]
    end

    it "is the pattern of the innermost router" do
      inner = Mux::Router.new
      inner.get("/api/users/:id") { |context| context.response.print context.request.route_pattern }
      outer = Mux::Router.new
      outer.add_handler("/api/*", inner)

      test_request(outer, "GET", "/api/users/1").should end_with("\r\n\r\n/api/users/:id")
    end
  end
end
