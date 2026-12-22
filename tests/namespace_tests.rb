# One name, one place.
#
# Every file under app/ that says `class Game` opens the same class again, and
# Ruby lets a second `def` of a name replace the first without a word. That
# has cost a crash in a live test, and it left a whole touch layout for the
# title screen dead for months: defined in one file, quietly replaced by a
# namesake in another that happened to be required later.
#
# So the source is read and counted. mruby has no Regexp, hence the string
# work; the code is indented by StandardRB's rules, which is what makes two
# spaces and a `def` enough to go on.
require "tests/test_helper.rb"

class NamespaceTests
  # What the game loads, in the order it loads it: main.rb and all it requires.
  def sources(args)
    main = args.gtk.read_file("app/main.rb") || ""
    required = main.split("\n").select { |line| line.start_with?("require \"app/") }
                   .map { |line| line.split("\"")[1] }
    required + ["app/main.rb"]
  end

  # Everything defined straight inside a class body, as [class, kind, name, file].
  def definitions(args)
    found = []
    sources(args).each do |path|
      owner = nil
      (args.gtk.read_file(path) || "").split("\n").each do |line|
        if line.start_with?("class ") || line.start_with?("module ")
          owner = line.split(" ")[1]
        elsif owner && line.start_with?("  def ")
          name = line[6..-1].split("(")[0].split(" ")[0]
          found << [owner, :method, name, path]
        elsif owner && line.start_with?("  ") && line[2] != " " && line.include?(" = ")
          name = line.strip.split(" ")[0]
          found << [owner, :constant, name, path] if name == name.upcase && name[0] != "@" && name[0] != "#"
        end
      end
    end
    found
  end

  def twice(args, kind)
    places = {}
    definitions(args).each do |owner, what, name, path|
      next unless what == kind

      (places["#{owner}##{name}"] ||= []) << path
    end
    places.select { |_, paths| paths.length > 1 }.map { |name, paths| "#{name} (#{paths.join(", ")})" }
  end

  def test_the_source_is_really_being_read(args, assert)
    names = definitions(args).select { |owner, kind, _, _| owner == "Game" && kind == :method }.map { |row| row[2] }

    assert.true! sources(args).length >= 40, "found #{sources(args).length} files"
    assert.true! names.include?("tick") && names.include?("render_world"), "and the methods in them"
  end

  def test_no_method_is_defined_twice(args, assert)
    doubled = twice(args, :method)

    puts "defined twice: #{doubled.join("; ")}" unless doubled.empty?
    assert.equal! doubled, [], "a second def replaces the first without a word"
  end

  def test_no_constant_is_assigned_twice(args, assert)
    doubled = twice(args, :constant)

    puts "assigned twice: #{doubled.join("; ")}" unless doubled.empty?
    assert.equal! doubled, []
  end
end
