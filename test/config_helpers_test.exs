defmodule ConfigHelperTests do
  use ExUnit.Case
  doctest ConfigHelpers

  import ConfigHelpers

  setup do
    set_process_env(:dev)

    on_exit(fn ->
      System.delete_env("FOO_TEST")
      System.delete_env("DISABLED_FOO_TEST")
    end)
  end

  describe "get_env with defaults" do
    test "gets env-specific default" do
      set_process_env(:dev)
      assert "some-default" == get_env("FOO_TEST", dev: "some-default")

      assert_raise ConfigHelpers.EnvError, fn ->
        set_process_env(:test)
        get_env("FOO_TEST", dev: "localhost")
      end
    end

    test "falls back to generic default" do
      set_process_env(:dev)
      assert "dev-default" == get_env("FOO_TEST", dev: "dev-default", default: "generic-default")

      set_process_env(:test)

      assert "generic-default" ==
               get_env("FOO_TEST", dev: "dev-default", default: "generic-default")
    end

    test "supports generic default shorthand that works in all envs" do
      for env <- [:dev, :test, :prod] do
        set_process_env(env)
        assert "generic-default" == get_env("FOO_TEST", "generic-default")
      end
    end

    test "supports `non_prod` pseudo-env" do
      set_process_env(:dev)
      assert "localhost" == get_env("FOO_TEST", non_prod: "localhost")

      set_process_env(:test)
      assert "localhost" == get_env("FOO_TEST", non_prod: "localhost")

      assert_raise ConfigHelpers.EnvError, fn ->
        set_process_env(:prod)
        get_env("FOO_TEST", non_prod: "localhost")
      end
    end

    test "spcific env take precedence over `non_prod`" do
      set_process_env(:test)
      assert "test-host" == get_env("FOO_TEST", non_prod: "localhost", test: "test-host")
    end

    test "empty environment variables are only allowed when allow_empty is set" do
      System.put_env("FOO_TEST", "")

      set_process_env(:dev)
      assert "localhost" == get_env("FOO_TEST", non_prod: "localhost")

      set_process_env(:dev)
      assert "" == get_env("FOO_TEST", non_prod: "localhost", allow_empty: true)

      assert_raise ConfigHelpers.EnvError, fn ->
        get_env("FOO_TEST")
      end
    end
  end

  describe "get_env with as: integer" do
    test "supports casting env value to integer" do
      System.put_env("FOO_TEST", "10")
      assert 10 == get_env("FOO_TEST", as: :integer)

      System.put_env("FOO_TEST", "-42")
      assert -42 == get_env("FOO_TEST", as: :integer)

      assert_raise ArgumentError, fn ->
        System.put_env("FOO_TEST", "")
        get_env("FOO_TEST", as: :integer, allow_empty: true)
      end

      assert_raise ArgumentError, fn ->
        System.put_env("FOO_TEST", "foo")
        get_env("FOO_TEST", as: :integer)
      end
    end

    test "supports casting default values to integer" do
      assert 42 == get_env("FOO_TEST", "42", as: :integer)

      set_process_env(:dev)
      assert 42 == get_env("FOO_TEST", dev: "42", as: :integer)
    end

    test "supports passing through integer default values" do
      assert 42 == get_env("FOO_TEST", 42, as: :integer)

      set_process_env(:dev)
      assert 42 == get_env("FOO_TEST", dev: 42, as: :integer)
    end

    test "automatically casts to integer if default is given as integer" do
      System.put_env("FOO_TEST", "42")

      set_process_env(:dev)

      assert "42" == get_env("FOO_TEST", "12")
      assert 42 == get_env("FOO_TEST", 12)
      assert 42 == get_env("FOO_TEST", prod: 12)
    end
  end

  describe "get_env with as: pos_integer / non_neg_integer" do
    test "casts values within bounds" do
      System.put_env("FOO_TEST", "1")
      assert 1 == get_env("FOO_TEST", as: :pos_integer)

      System.put_env("FOO_TEST", "0")
      assert 0 == get_env("FOO_TEST", as: :non_neg_integer)
    end

    test "raises for values out of bounds, naming the variable" do
      System.put_env("FOO_TEST", "0")
      assert_raise ArgumentError, ~r/"FOO_TEST"/, fn -> get_env("FOO_TEST", as: :pos_integer) end

      System.put_env("FOO_TEST", "-1")
      assert_raise ArgumentError, ~r/"FOO_TEST"/, fn -> get_env("FOO_TEST", as: :pos_integer) end

      assert_raise ArgumentError, ~r/"FOO_TEST"/, fn ->
        get_env("FOO_TEST", as: :non_neg_integer)
      end
    end

    test "raises for non-integer values" do
      for value <- ["foo", "1.5"], type <- [:pos_integer, :non_neg_integer] do
        System.put_env("FOO_TEST", value)
        assert_raise ArgumentError, ~r/"FOO_TEST"/, fn -> get_env("FOO_TEST", as: type) end
      end
    end

    test "casts and validates default values" do
      assert 42 == get_env("FOO_TEST", "42", as: :pos_integer)
      assert 0 == get_env("FOO_TEST", 0, as: :non_neg_integer)
      assert_raise ArgumentError, fn -> get_env("FOO_TEST", 0, as: :pos_integer) end
    end
  end

  describe "get_env with nil default" do
    test "returns nil regardless of the type" do
      for type <- [:integer, :pos_integer, :non_neg_integer, :boolean] do
        assert nil == get_env("FOO_TEST", nil, as: type)
        assert nil == get_env("FOO_TEST", default: nil, as: type)
      end
    end

    test "still casts the value if the variable is set" do
      System.put_env("FOO_TEST", "42")
      assert 42 == get_env("FOO_TEST", default: nil, as: :integer)
    end
  end

  describe "get_env with as: boolean" do
    test "supports casting env value to boolean" do
      System.put_env("FOO_TEST", "")
      assert false == get_env("FOO_TEST", as: :boolean, allow_empty: true)

      System.put_env("FOO_TEST", "meh")
      assert false == get_env("FOO_TEST", as: :boolean)

      System.put_env("FOO_TEST", "true")
      assert true == get_env("FOO_TEST", as: :boolean)
    end

    test "supports casting default values to boolean" do
      assert false == get_env("FOO_TEST", "false", as: :boolean)

      set_process_env(:dev)
      assert false == get_env("FOO_TEST", dev: "0", as: :boolean)

      assert true == get_env("FOO_TEST", non_prod: "1", as: :boolean)
    end

    test "supports passing through boolean default values" do
      set_process_env(:dev)
      assert false == get_env("FOO_TEST", dev: false, as: :boolean)

      assert true == get_env("FOO_TEST", non_prod: true, as: :boolean)
    end

    test "automatically casts to boolean if default is given as boolean" do
      System.put_env("FOO_TEST", "true")

      set_process_env(:dev)

      assert "true" == get_env("FOO_TEST", "true")
      assert true == get_env("FOO_TEST", false)
      assert true == get_env("FOO_TEST", prod: false)
    end
  end

  describe "get_env with disabled env var" do
    test "returns nil if env var is disabled, no env var" do
      System.put_env("DISABLED_FOO_TEST", "true")
      assert nil == get_env("FOO_TEST")
    end

    test "returns nil if env var is disabled, env var set" do
      System.put_env("DISABLED_FOO_TEST", "true")
      System.put_env("FOO_TEST", "bar")
      assert nil == get_env("FOO_TEST")
    end

    test "returns nil if env var is disabled and a cast is configured or inferred" do
      System.put_env("DISABLED_FOO_TEST", "true")
      System.put_env("FOO_TEST", "bar")

      for type <- [:integer, :pos_integer, :non_neg_integer, :boolean] do
        assert nil == get_env("FOO_TEST", as: type)
      end

      assert nil == get_env("FOO_TEST", 42)
      assert nil == get_env("FOO_TEST", true)
    end

    test "returns env var if the disabled flag is falsy" do
      System.put_env("DISABLED_FOO_TEST", "false")
      System.put_env("FOO_TEST", "bar")
      assert "bar" == get_env("FOO_TEST")
    end
  end

  defp set_process_env(env) do
    Process.put({Config, :opts}, {env})

    on_exit(fn ->
      Process.delete({Config, :opts})
    end)
  end
end
