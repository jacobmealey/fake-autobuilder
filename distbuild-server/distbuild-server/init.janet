(import pq)
(import spork/stream)

(defn discover_builders
  `Returns array of builder names`
  [conn]
  (def builders (array/new 100))
  (each builder
      (values
       (pq/all conn "select * from builder b;"))
    (array/push builders { :name (get builder :name)
			  :arch (get builder :architecture)}))
  builders)

(def command-peg
  '{:command (<- (choice
	      "help"
	      "build"
	      "package"
	      "maintainer") :cmd)
    :argument (<- (some (range "az" "AZ")) :args)
    :main (sequence :command (any (sequence :s :argument)))
    })

(def helptext
  ``
  distbuilder repl: more to come!
  ``)

(defn parse
  `Parses a string and returns actions to perform on the disbuilder database`
  [commandstring]
  (def command (peg/match command-peg commandstring))
  (case (get command 0)
    "help" { :base "help" }
     "maintainer" { :base "maintainer" }
     "package" { :base "package" }
     "build" { :base "build" :args (array/slice command 1)}
     { :base :unknown }))

(defn list-maintainers
  `List all maintainers`
  [conn]
  (print "| Maintainers")
  (print "|------------")
  (each maintainer
      (values
       (pq/all conn "select * from maintainer;"))
    (print "| " (get maintainer :fname) " " (get maintainer :lname))))

(defn list-packages
  `list all packages`
  [conn]
  (print "package, needs build")
  (each package 
      (values
       (pq/all conn "select * from package p;"))
    (print (get package :packagae_name) ", " (get package :needs_build))))

(defn list-builders
  `list all builders`
  [conn]
  (print "Builders")
  (each builder (discover_builders conn)
    (print (builder :name) " -- " (builder :arch))))

(defn handle-builders
  `callback for handling builders argument`
  [conn args]
  (case (get args 0)
    "list" (list-builders conn)
    (print "Unexpected arg " (get args 0))))


(defn main
  [& args]
  (def conn (pq/connect "postgresql://postgres:chinook@localhost?dbname=distbuild"))
  (def repl (stream/lines (stream/make-stdin)))
  (while (not= (fiber/status repl) :dead)
    (prin ">> ")
    (flush)
    (def commandstring (resume repl))
    (let [command (parse commandstring)]
      (case (get command :base)
	"help" (print helptext)
	"maintainer" (list-maintainers conn)
	"package" (list-packages conn)
	"build" (handle-builders conn (get command :args))
	(print "Unknown command, try help")))))
