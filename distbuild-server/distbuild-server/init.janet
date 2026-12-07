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
    :argument (<- (some (any (choice (range "az" "AZ") "_" (range "09")))) :args)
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
    "package" { :base "package" :args (array/slice command 1)}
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
    (print (get package :package_name) ", " (get package :needs_build))))

(defn list-builders
  `list all builders`
  [conn]
  (print "Builders")
  (each builder (discover_builders conn)
    (print (builder :name) " -- " (builder :arch))))

(defn list-build-history
  `List the history for a given builder`
  [builder conn]
  (print builder)
  (each  build
      (values
       (pq/all conn
	       `select package_name, b.build_duration from package_build
                    natural join build b
                    natural join builder
                    natural join package p where builder."name" = $1;`
	       builder))
    (print "history for " builder
	   " " (get build :package_name)
	   " " (get build :build_duration))))

(defn packages-need-build
  `Returns a list of packages which need to be build`
  [conn arch]
  (def pkgs @[])
  (each pkg
      (values
       (pq/all conn
	    `select p.package_name from package p
 	     natural join packager_arch pa
             where pa.architecture = $1 and needs_build = 1;` arch))
    (do
      (array/push pkgs pkg)
      (print (pkg :package_name)))
  pkgs))

(defn handle-builders
  `callback for handling builders argument`
  [conn args]
  (def helptext
    `usage:
       list              List available builders
       history [builder] Get the history of builder
    `)
  (print (get args 0))
  (case (get args 0)
    "list" (list-builders conn)
    "needs" (packages-need-build conn (get args 1))
    "history" (if-let [builder (get args 1)]
		(list-build-history builder conn)
		(print helptext))
    (print helptext)))



(defn user-prompt
  `prompt the user for input,  prompt is printed before the stream`
  [u-prompt]
  (def repl (stream/lines (stream/make-stdin)))
  (let [input
	(if (not= (fiber/status repl) :dead)
	  (do
	    (prin u-prompt " ")
	    (flush)
	    (resume repl))
	  "Failed to acquire stdin")]
    input))

(defn user-prompt-many
  `like user-prompt, but reads multiple white space delimited fields
   returns an array of each field`
  [u-prompt]
  (string/split  " " (user-prompt u-prompt)))


(defn create-package
  `Interactive prompt for creating a new package`
  [conn]
  (def repl (stream/lines (stream/make-stdin)))
  (print "new package wizard")
  # use -01- in the field so the prompts go in the right
  # order. Probably a nicer way to do this, but it's good nuff.
  (def pkg {:package-02-arch (user-prompt-many "Architecture(s):")
	    :package-01-name (user-prompt "Package Name:")
	    :package-03-maintainer (user-prompt "Maintainer:")})
  (pq/exec conn `begin transaction;`)
  (pq/exec conn
	   `insert into package(package_name, needs_build) values($1, 0);`
	   (get pkg :package-01-name))
  (each arch (pkg :package-02-arch)
    (pq/exec conn
	     `insert into packager_arch values(
		(select package_id from package where package_name=$1),
		$2
	    );`
	     (get pkg :package-01-name)
	     arch))
  (pq/exec conn
	   `insert into package_maintainer values(
                (select maintainer_id from maintainer where email=$1),
                (select package_id from package where package_name=$2),
                CURRENT_DATE,
                NULL);`
	   (get pkg :package-03-maintainer)
	   (get pkg :package-01-name))
  (pq/exec conn
	   `commit;`)
  pkg)



(defn package-info
  `List of information for a specific package`
  [conn package-name]
  (print "Info for " package-name)

  (def all-info @{:email "" :needs_build 0 :archs @[] })
  (each pkg-info 
      (values
       (pq/all conn
	       `select m.email, pa.architecture, p.needs_build   from package p
	    natural join package_maintainer pm
	    natural join maintainer m 
	    natural join packager_arch pa
	    where p.package_name  = $1;` package-name))
    (do
      (put all-info :email (get pkg-info :email))
      (put all-info :needs_build (pkg-info :needs_build))
      (put all-info :archs (array/push (or (all-info :archs) @[]) (pkg-info :architecture)))))
    all-info)

(defn print-package-info
  `prints the results from package-info`
  [pkg-info]
  (print "Maintainer: " (pkg-info :email))
  (print "Architectures: " (string/join (pkg-info :archs) " "))
  (print "Needs build: "  (if (= (pkg-info :needs_build) 1) "yes" "no")))

(defn build-package
  `Build a specific package, or build all of them if package is 'all'`
  [conn package]
  (case package
    "all" (pq/exec conn "update package set needs_build=1;")
    nil (error "expected some package name")
    (pq/exec conn "update package set needs_build=1 where package_name = $1;" package)))

(defn handle-package
  `callback for handling package argument` 
  [conn args]
  (def helptext
    `usage:
       create         Create a new package
       list           List packages in the system
       info [package] Show info about a specific package`)
  (case (get args 0)
    "list" (list-packages conn)
    "create" (let [pkg (create-package conn)]
	       (do
		 (print (get pkg :package-01-name))
		 (print (string/join (get pkg :package-02-arch) " "))))
    "info" (print-package-info (package-info conn (get args 1)))
    "build" (build-package conn (get args 1))
    (print helptext)))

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
	"package" (handle-package conn (get command :args))
	"build" (handle-builders conn (get command :args))
	(print "Unknown command, try help")))))
