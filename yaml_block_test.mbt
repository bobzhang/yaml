///|
test "parse block maps" {
  let input =
    #|a: 1
    #|b: true
    #|c: hello world
    #|
  assert_eq(
    @yaml.parse_yaml(input),
    @yaml.Yaml::Map([
      (@yaml.Yaml::String("a"), @yaml.Yaml::Int(1)),
      (@yaml.Yaml::String("b"), @yaml.Yaml::Bool(true)),
      (@yaml.Yaml::String("c"), @yaml.Yaml::String("hello world")),
    ]),
  )
}

///|
test "parse empty mapping keys" {
  let input =
    #|: a
    #|: b
    #|
  let docs = @yaml.parse_yaml_stream_raw(input)
  guard docs.length() == 1 else { fail("expected single doc") }
  assert_eq(
    docs[0],
    @yaml.Yaml::Map([
      (@yaml.Yaml::Null, @yaml.Yaml::String("a")),
      (@yaml.Yaml::Null, @yaml.Yaml::String("b")),
    ]),
  )
}

///|
test "parse bom at start" {
  let input = "\u{feff}a: 1"
  assert_eq(
    @yaml.parse_yaml(input),
    @yaml.Yaml::Map([(@yaml.Yaml::String("a"), @yaml.Yaml::Int(1))]),
  )
}

///|
test "parse block sequences" {
  let input =
    #|- 1
    #|- 2
    #|- 3
    #|
  assert_eq(
    @yaml.parse_yaml(input),
    @yaml.Yaml::Seq([@yaml.Yaml::Int(1), @yaml.Yaml::Int(2), @yaml.Yaml::Int(3)]),
  )
}

///|
test "parse nested block collections" {
  let input =
    #|root:
    #|  - name: first
    #|    value: 1
    #|  - name: second
    #|    value: 2
    #|
  assert_eq(
    @yaml.parse_yaml(input),
    @yaml.Yaml::Map([
      (
        @yaml.Yaml::String("root"),
        @yaml.Yaml::Seq([
          @yaml.Yaml::Map([
            (@yaml.Yaml::String("name"), @yaml.Yaml::String("first")),
            (@yaml.Yaml::String("value"), @yaml.Yaml::Int(1)),
          ]),
          @yaml.Yaml::Map([
            (@yaml.Yaml::String("name"), @yaml.Yaml::String("second")),
            (@yaml.Yaml::String("value"), @yaml.Yaml::Int(2)),
          ]),
        ]),
      ),
    ]),
  )
}

///|
test "parse nested block sequences" {
  let input =
    #|- - a
    #|  - b
    #|- c
    #|
  assert_eq(
    @yaml.parse_yaml(input),
    @yaml.Yaml::Seq([
      @yaml.Yaml::Seq([@yaml.Yaml::String("a"), @yaml.Yaml::String("b")]),
      @yaml.Yaml::String("c"),
    ]),
  )
}

///|
test "parse indentless sequences" {
  let input =
    #|key:
    #|- a
    #|- b
    #|
  assert_eq(
    @yaml.parse_yaml(input),
    @yaml.Yaml::Map([
      (
        @yaml.Yaml::String("key"),
        @yaml.Yaml::Seq([@yaml.Yaml::String("a"), @yaml.Yaml::String("b")]),
      ),
    ]),
  )
}

///|
test "parse tagged indentless sequences" {
  let input =
    #|sequence: !!seq
    #|- entry
    #|- nested
    #|
  assert_eq(
    @yaml.parse_yaml(input),
    @yaml.Yaml::Map([
      (
        @yaml.Yaml::String("sequence"),
        @yaml.Yaml::Tagged(
          tag="tag:yaml.org,2002:seq",
          value=@yaml.Yaml::Seq([
            @yaml.Yaml::String("entry"),
            @yaml.Yaml::String("nested"),
          ]),
        ),
      ),
    ]),
  )
}

///|
test "reject inline sequence after key" {
  let input =
    #|key: - a
    #|     - b
    #|
  let result : Result[@yaml.Yaml, @yaml.ParseError] = Ok(
    @yaml.parse_yaml(input),
  ) catch {
    err => Err(err)
  }
  guard result is Err(@yaml.ParseError::InvalidIndent(_)) else {
    fail("expected invalid indent error")
  }
}

///|
test "parse block scalars and negatives" {
  assert_eq(@yaml.parse_yaml("hello world"), @yaml.Yaml::String("hello world"))
  assert_eq(@yaml.parse_yaml("-1"), @yaml.Yaml::Int(-1))
}

///|
test "parse top-level multiline plain scalars" {
  let input =
    #|hello
    #|world
    #|
  assert_eq(@yaml.parse_yaml(input), @yaml.Yaml::String("hello world"))
}

///|
test "parse block scalars" {
  let literal_input =
    #|literal: |
    #|  a
    #|  b
    #|
  let literal_value =
    #|a
    #|b
    #|
  assert_eq(
    @yaml.parse_yaml(literal_input),
    @yaml.Yaml::Map([
      (@yaml.Yaml::String("literal"), @yaml.Yaml::String(literal_value)),
    ]),
  )
  let folded_input =
    #|folded: >
    #|  a
    #|  b
    #|
    #|  c
    #|
  let folded_value =
    #|a b
    #|c
    #|
  assert_eq(
    @yaml.parse_yaml(folded_input),
    @yaml.Yaml::Map([
      (@yaml.Yaml::String("folded"), @yaml.Yaml::String(folded_value)),
    ]),
  )
  let strip_input =
    #|strip: |-
    #|  a
    #|
  assert_eq(
    @yaml.parse_yaml(strip_input),
    @yaml.Yaml::Map([(@yaml.Yaml::String("strip"), @yaml.Yaml::String("a"))]),
  )
  let keep_input =
    #|keep: |+
    #|  a
    #|
    #|
  let keep_value = "a\n\n"
  assert_eq(
    @yaml.parse_yaml(keep_input),
    @yaml.Yaml::Map([
      (@yaml.Yaml::String("keep"), @yaml.Yaml::String(keep_value)),
    ]),
  )
  let indent_input =
    #|indented: |2
    #|  a
    #|  b
    #|
  let indent_value =
    #|a
    #|b
    #|
  assert_eq(
    @yaml.parse_yaml(indent_input),
    @yaml.Yaml::Map([
      (@yaml.Yaml::String("indented"), @yaml.Yaml::String(indent_value)),
    ]),
  )
}

///|
test "parse multiline quoted scalars" {
  let folded_input = "\"\n  foo\n\"\n"
  assert_eq(@yaml.parse_yaml(folded_input), @yaml.Yaml::String(" foo "))
  let empty_space = "'\n  '\n"
  assert_eq(@yaml.parse_yaml(empty_space), @yaml.Yaml::String(" "))
  let empty_line = "'\n\n  '\n"
  assert_eq(@yaml.parse_yaml(empty_line), @yaml.Yaml::String("\n"))
}

///|
test "parse empty block scalar with chomp keep" {
  let input =
    #|empty: |+
    #|
  assert_eq(
    @yaml.parse_yaml(input),
    @yaml.Yaml::Map([(@yaml.Yaml::String("empty"), @yaml.Yaml::String("\n"))]),
  )
}

///|
test "reject invalid block scalar indicators" {
  let zero_input =
    #|a: |0
    #|  b
    #|
  let zero_result : Result[@yaml.Yaml, @yaml.ParseError] = Ok(
    @yaml.parse_yaml(zero_input),
  ) catch {
    err => Err(err)
  }
  guard zero_result is Err(@yaml.ParseError::InvalidIndent(_)) else {
    fail("expected invalid indent indicator error")
  }
  let multi_digit_input =
    #|a: |10
    #|  b
    #|
  let multi_result : Result[@yaml.Yaml, @yaml.ParseError] = Ok(
    @yaml.parse_yaml(multi_digit_input),
  ) catch {
    err => Err(err)
  }
  guard multi_result is Err(@yaml.ParseError::InvalidIndent(_)) else {
    fail("expected invalid indent indicator error")
  }
  let trailing_input =
    #|a: |1---
    #|  b
    #|
  let trailing_result : Result[@yaml.Yaml, @yaml.ParseError] = Ok(
    @yaml.parse_yaml(trailing_input),
  ) catch {
    err => Err(err)
  }
  guard trailing_result is Err(@yaml.ParseError::InvalidIndent(_)) else {
    fail("expected invalid indicator trailing error")
  }
}

///|
test "parse explicit mapping keys" {
  let input =
    #|? key1
    #|: value1
    #|? key2: value2
    #|
  assert_eq(
    @yaml.parse_yaml(input),
    @yaml.Yaml::Map([
      (@yaml.Yaml::String("key1"), @yaml.Yaml::String("value1")),
      (
        @yaml.Yaml::Map([
          (@yaml.Yaml::String("key2"), @yaml.Yaml::String("value2")),
        ]),
        @yaml.Yaml::Null,
      ),
    ]),
  )
}

///|
test "parse explicit key with nested node" {
  let input =
    #|?
    #|  - a
    #|  - b
    #|: 1
    #|
  assert_eq(
    @yaml.parse_yaml(input),
    @yaml.Yaml::Map([
      (
        @yaml.Yaml::Seq([@yaml.Yaml::String("a"), @yaml.Yaml::String("b")]),
        @yaml.Yaml::Int(1),
      ),
    ]),
  )
}

///|
test "parse multiline plain scalars" {
  let input =
    #|key: line1
    #|  line2
    #|  line3
    #|
  assert_eq(
    @yaml.parse_yaml(input),
    @yaml.Yaml::Map([
      (@yaml.Yaml::String("key"), @yaml.Yaml::String("line1 line2 line3")),
    ]),
  )
}

///|
test "reject mapping in multiline plain scalar" {
  let input =
    #|this
    #| is
    #|  invalid: x
    #|
  let result : Result[@yaml.Yaml, @yaml.ParseError] = Ok(
    @yaml.parse_yaml(input),
  ) catch {
    err => Err(err)
  }
  guard result is Err(@yaml.ParseError::InvalidIndent(_)) else {
    fail("expected invalid indent error")
  }
}

///|
test "parse explicit value indicator" {
  let input =
    #|key
    #|: value
    #|
  assert_eq(
    @yaml.parse_yaml(input),
    @yaml.Yaml::Map([(@yaml.Yaml::String("key"), @yaml.Yaml::String("value"))]),
  )
}

///|
test "parse multiline plain scalars in sequences" {
  let input =
    #|- line1
    #|  line2
    #|
  assert_eq(
    @yaml.parse_yaml(input),
    @yaml.Yaml::Seq([@yaml.Yaml::String("line1 line2")]),
  )
}

///|
test "parse anchored nested values" {
  let input =
    #|root: &node
    #|  key: 1
    #|
  assert_eq(
    @yaml.parse_yaml(input),
    @yaml.Yaml::Map([
      (
        @yaml.Yaml::String("root"),
        @yaml.Yaml::Anchor(
          name="node",
          value=@yaml.Yaml::Map([
            (@yaml.Yaml::String("key"), @yaml.Yaml::Int(1)),
          ]),
        ),
      ),
    ]),
  )
}

///|
test "parse compact block map with nested map value" {
  let no_sibling =
    #|items:
    #|  - default:
    #|      negative: []
    #|      positive: []
    #|
  assert_eq(
    @yaml.parse_yaml(no_sibling),
    @yaml.Yaml::Map([
      (
        @yaml.Yaml::String("items"),
        @yaml.Yaml::Seq([
          @yaml.Yaml::Map([
            (
              @yaml.Yaml::String("default"),
              @yaml.Yaml::Map([
                (@yaml.Yaml::String("negative"), @yaml.Yaml::Seq([])),
                (@yaml.Yaml::String("positive"), @yaml.Yaml::Seq([])),
              ]),
            ),
          ]),
        ]),
      ),
    ]),
  )
  let with_sibling =
    #|items:
    #|  - default:
    #|      negative: []
    #|      positive: []
    #|    type: object
    #|
  assert_eq(
    @yaml.parse_yaml(with_sibling),
    @yaml.Yaml::Map([
      (
        @yaml.Yaml::String("items"),
        @yaml.Yaml::Seq([
          @yaml.Yaml::Map([
            (
              @yaml.Yaml::String("default"),
              @yaml.Yaml::Map([
                (@yaml.Yaml::String("negative"), @yaml.Yaml::Seq([])),
                (@yaml.Yaml::String("positive"), @yaml.Yaml::Seq([])),
              ]),
            ),
            (@yaml.Yaml::String("type"), @yaml.Yaml::String("object")),
          ]),
        ]),
      ),
    ]),
  )
}

///|
test "parse compact block collections with extra spaces after indicator" {
  let seq_map =
    #|-   a:
    #|      nested: 1
    #|    b: 2
    #|
  assert_eq(
    @yaml.parse_yaml(seq_map),
    @yaml.Yaml::Seq([
      @yaml.Yaml::Map([
        (
          @yaml.Yaml::String("a"),
          @yaml.Yaml::Map([(@yaml.Yaml::String("nested"), @yaml.Yaml::Int(1))]),
        ),
        (@yaml.Yaml::String("b"), @yaml.Yaml::Int(2)),
      ]),
    ]),
  )
  let explicit_key_map =
    #|?   a:
    #|      nested: 1
    #|    b: 2
    #|: value
    #|
  assert_eq(
    @yaml.parse_yaml(explicit_key_map),
    @yaml.Yaml::Map([
      (
        @yaml.Yaml::Map([
          (
            @yaml.Yaml::String("a"),
            @yaml.Yaml::Map([(@yaml.Yaml::String("nested"), @yaml.Yaml::Int(1))]),
          ),
          (@yaml.Yaml::String("b"), @yaml.Yaml::Int(2)),
        ]),
        @yaml.Yaml::String("value"),
      ),
    ]),
  )
  let explicit_value_map =
    #|? key
    #|:   a:
    #|      nested: 1
    #|    b: 2
    #|
  assert_eq(
    @yaml.parse_yaml(explicit_value_map),
    @yaml.Yaml::Map([
      (
        @yaml.Yaml::String("key"),
        @yaml.Yaml::Map([
          (
            @yaml.Yaml::String("a"),
            @yaml.Yaml::Map([(@yaml.Yaml::String("nested"), @yaml.Yaml::Int(1))]),
          ),
          (@yaml.Yaml::String("b"), @yaml.Yaml::Int(2)),
        ]),
      ),
    ]),
  )
  let explicit_key_seq =
    #|?   - a
    #|    - b
    #|: value
    #|
  assert_eq(
    @yaml.parse_yaml(explicit_key_seq),
    @yaml.Yaml::Map([
      (
        @yaml.Yaml::Seq([@yaml.Yaml::String("a"), @yaml.Yaml::String("b")]),
        @yaml.Yaml::String("value"),
      ),
    ]),
  )
}

///|
test "parse compact block sequence with nested sequence and sibling" {
  let input =
    #|- -
    #|    - x
    #|  - y
    #|
  assert_eq(
    @yaml.parse_yaml(input),
    @yaml.Yaml::Seq([
      @yaml.Yaml::Seq([
        @yaml.Yaml::Seq([@yaml.Yaml::String("x")]),
        @yaml.Yaml::String("y"),
      ]),
    ]),
  )
}

///|
test "reject over-indented sibling in compact block map" {
  let input =
    #|- a: 1
    #|    b: 2
    #|
  let result : Result[@yaml.Yaml, @yaml.ParseError] = Ok(
    @yaml.parse_yaml(input),
  ) catch {
    err => Err(err)
  }
  guard result is Err(_) else {
    fail("expected parse error for over-indented sibling in compact map")
  }
}

///|
test "reject tab before compact block map and continuation after inline comment" {
  let tab_input = "-\ta: 1\n  b: 2\n"
  let tab_result : Result[@yaml.Yaml, @yaml.ParseError] = Ok(
    @yaml.parse_yaml(tab_input),
  ) catch {
    err => Err(err)
  }
  guard tab_result is Err(@yaml.ParseError::InvalidIndent(_)) else {
    fail("expected invalid indent error for tab before compact map")
  }
  let comment_input =
    #|- a: hello # comment
    #|    world
    #|  b: 2
    #|
  let comment_result : Result[@yaml.Yaml, @yaml.ParseError] = Ok(
    @yaml.parse_yaml(comment_input),
  ) catch {
    err => Err(err)
  }
  guard comment_result is Err(_) else {
    fail("expected parse error for continuation after inline comment")
  }
}

///|
test "parse large sequence of compact block maps" {
  let sb = StringBuilder()
  sb.write_string("items:\n")
  let count = 1000
  for i in 0..<count {
    sb.write_string("  - nested:\n")
    sb.write_string("      index: ")
    sb.write_string(i.to_string())
    sb.write_string("\n")
    sb.write_string("    flag: true\n")
  }
  let parsed = @yaml.parse_yaml(sb.to_string())
  match parsed {
    @yaml.Yaml::Map([(@yaml.Yaml::String("items"), @yaml.Yaml::Seq(items))]) => {
      assert_eq(items.length(), count)
      assert_eq(
        items[0],
        @yaml.Yaml::Map([
          (
            @yaml.Yaml::String("nested"),
            @yaml.Yaml::Map([(@yaml.Yaml::String("index"), @yaml.Yaml::Int(0))]),
          ),
          (@yaml.Yaml::String("flag"), @yaml.Yaml::Bool(true)),
        ]),
      )
      assert_eq(
        items[count - 1],
        @yaml.Yaml::Map([
          (
            @yaml.Yaml::String("nested"),
            @yaml.Yaml::Map([
              (@yaml.Yaml::String("index"), @yaml.Yaml::Int(count - 1)),
            ]),
          ),
          (@yaml.Yaml::String("flag"), @yaml.Yaml::Bool(true)),
        ]),
      )
    }
    _ => fail("expected top-level items sequence")
  }
}
