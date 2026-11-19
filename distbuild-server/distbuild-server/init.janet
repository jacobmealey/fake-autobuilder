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
    :argument (<- (any (sequence (range "az" "AZ"))))
    :main (sequence :command (any :argument))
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
    "help" :help
     "maintainer" :maintainer
     "package" :package
     "build" :build
     :unknown))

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

(defn main
  [& args]
  (def conn (pq/connect "postgresql://postgres:chinook@localhost?dbname=distbuild"))
  (def repl (stream/lines (stream/make-stdin)))
  (while (not= (fiber/status repl) :dead)
    (prin ">> ")
    (flush)
    (def commandstring (resume repl))
    (case (parse commandstring)
      :help (print helptext)
      :maintainer (list-maintainers conn)
      :package (list-packages conn)
      :build (list-builders conn)
      (print "Unknown command, try help"))))
