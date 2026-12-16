(import pq)
(import spork/stream)
(import ./credentials :as credentials)

(defn hello
  `Return the basic module greeting`
  []
  "Hello!")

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
    :argument (<- (some (any (choice (range "az" "AZ") "_" "-" "." "@" (range "09")))) :args)
    :main (sequence :command (any (sequence :s :argument)))
   })

(def helptext
  ``
  distbuilder commands:
    help                                Show this help
    maintainer list|create|delete <email>
    package create|list|info <package>|build <package|all>|delete <package>
    build list|needs [architecture]|history <builder>|history architecture <architecture>|history maintainer <email>

  Use "maintainer help" or "package help" for command details.
  ``)

(defn parse
  `Parses a string and returns actions to perform on the disbuilder database`
  [commandstring]
  (def command (peg/match command-peg commandstring))
  (case (get command 0)
    "help" { :base "help" }
    "maintainer" { :base "maintainer" :args (array/slice command 1)}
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
    (print "| " (maintainer :fname) " " (maintainer :lname) " " (maintainer :email))))

(defn delete-maintainer
  `Delete a maintainer and its package relationships`
  [conn email]
  (if (or (nil? email) (= email ""))
    (error "expected a maintainer email")
    (do
      (pq/exec conn "begin transaction;")
      (pq/exec conn
               `delete from package_maintainer
                where maintainer_id =
                  (select maintainer_id from maintainer where email = $1);`
               email)
      (pq/exec conn "delete from maintainer where email = $1;" email)
      (pq/exec conn "commit;"))))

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

(defn print-build-history-row
  `Print one build history row`
  [build]
  (print
    (build :build_id)
    " " (build :package_name)
    " " (build :builder_name)
    " " (build :architecture)
    " " (build :status)
    " " (build :build_duration)))

(defn build-history-for-builder
  `Return build history rows for a builder name`
  [conn builder]
  (pq/all conn
           `select b.build_id, p.package_name, b.builder_id,
                   cast(b.build_date as text) as build_date,
                   b.status, b.build_duration,
                   br.name as builder_name, br.architecture
            from package_build pb
            join build b on b.build_id = pb.build_id
            join builder br on br.builder_id = b.builder_id
            join package p on p.package_id = pb.package_id
            where br.name = $1
            order by b.build_date desc, b.build_id desc;`
           builder))

(defn list-build-history
  `List the history for a given builder`
  [builder conn]
  (print "builder history for " builder)
  (each build (build-history-for-builder conn builder)
    (print-build-history-row build)))

(defn build-history-for-architecture
  `Return build history rows for an architecture`
  [conn architecture]
  (pq/all conn
           `select b.build_id, p.package_name, b.builder_id,
                   cast(b.build_date as text) as build_date,
                   b.status, b.build_duration,
                   br.name as builder_name, br.architecture
            from package_build pb
            join build b on b.build_id = pb.build_id
            join builder br on br.builder_id = b.builder_id
            join package p on p.package_id = pb.package_id
            where br.architecture = $1
            order by b.build_date desc, b.build_id desc;`
           architecture))

(defn list-build-history-by-architecture
  `List the history for a given architecture`
  [architecture conn]
  (print "architecture history for " architecture)
  (each build (build-history-for-architecture conn architecture)
    (print-build-history-row build)))

(defn build-history-for-maintainer
  `Return build history rows for a maintainer email`
  [conn email]
  (pq/all conn
           `select distinct b.build_id, p.package_name, b.builder_id,
                   cast(b.build_date as text) as build_date,
                   b.status, b.build_duration,
                   br.name as builder_name, br.architecture,
                   m.email as maintainer_email
            from package_build pb
            join build b on b.build_id = pb.build_id
            join builder br on br.builder_id = b.builder_id
            join package p on p.package_id = pb.package_id
            join package_maintainer pm on pm.package_id = p.package_id
            join maintainer m on m.maintainer_id = pm.maintainer_id
            where m.email = $1
            order by b.build_date desc, b.build_id desc;`
           email))

(defn build-history-for-package
  `Return build history rows for a package name`
  [conn package-name]
  (pq/all conn
           `select b.build_id, p.package_name, b.builder_id,
                   cast(b.build_date as text) as build_date,
                   b.status, b.build_duration,
                   br.name as builder_name, br.architecture
            from package_build pb
            join build b on b.build_id = pb.build_id
            join builder br on br.builder_id = b.builder_id
            join package p on p.package_id = pb.package_id
            where p.package_name = $1
            order by b.build_date desc, b.build_id desc;`
           package-name))

(defn list-build-history-by-maintainer
  `List the history for a given maintainer email`
  [email conn]
  (print "maintainer history for " email)
  (each build (build-history-for-maintainer conn email)
    (print-build-history-row build)))

(defn list-architecture-build-history
  `Compatibility name for architecture build-history listing`
  [architecture conn]
  (list-build-history-by-architecture architecture conn))

(defn list-maintainer-build-history
  `Compatibility name for maintainer build-history listing`
  [email conn]
  (list-build-history-by-maintainer email conn))


(defn packages-need-build
  `Returns a list of packages which need to be build`
  [conn &opt arch]
  (def pkgs @[])
  (each pkg
      (values
       (if arch
         (pq/all conn
                  `select distinct p.package_name from package p
                   natural join packager_arch pa
                   where pa.architecture = $1 and needs_build = 1;`
                  arch)
         (pq/all conn
                  `select distinct p.package_name from package p
                   natural join packager_arch pa
                   where needs_build = 1;`)))
    (array/push pkgs (get pkg :package_name)))
  pkgs)

(defn package-architectures
  `Returns the architectures supported by a package`
  [conn package-name]
  (def archs @[])
  (each row
      (pq/all conn
               `select pa.architecture
                from packager_arch pa
                join package p on p.package_id = pa.package_id
                where p.package_name = $1
                order by pa.architecture;`
               package-name)
    (array/push archs (get row :architecture)))
  archs)

(defn random-builder-for-package
  `Returns one random builder that supports the package architecture`
  [conn package-name architecture]
  (def rows
    (pq/all conn
             `select b.name, b.architecture
              from builder b
              join packager_arch pa
                on pa.architecture = b.architecture
              join package p
                on p.package_id = pa.package_id
              where p.package_name = $1
                and pa.architecture = $2
                and b.architecture = $2
              order by random()
              limit 1;`
             package-name
             architecture))
  (if (> (length rows) 0)
    (let [row (get rows 0)]
      {:name (get row :name)
       :arch (get row :architecture)})))

# print to stderr so we don't mangle our cli output
(defn builder-loop
  `loop that runs in a thread and builds packages`
  [conn]
  (while true
    (do
      # build using a random builder, and build all packages that need to be built
      (each pkg (packages-need-build conn)
        (let [archs (package-architectures conn pkg)]
          (var successful-builds 0)
          (each arch archs
            (let [builder (random-builder-for-package conn pkg arch)]
              (if builder
                (do
                  (eprint "Building " pkg " on " (builder :name)
                          " for " (builder :arch))
                  (pq/exec conn
                           `with new_build as (
                              insert into build(builder_id, build_date, status, build_duration)
                              values(
                                (select builder_id from builder
                                 where name = $1 and architecture = $2),
                                current_date,
                                'SUCCESS',
                                10)
                              returning build_id
                            )
                            insert into package_build(build_id, package_id)
                            select nb.build_id,
                                   (select package_id from package where package_name = $3)
                            from new_build nb;`
                           (builder :name)
                           (builder :arch)
                           pkg)
                  (set successful-builds (+ successful-builds 1))
                  (if (= successful-builds (length archs))
                    (pq/exec conn
                             `update package set needs_build = 0
                              where package_name = $1;`
                             pkg)))
                (eprint "No compatible builder found for package " pkg))))))
      (os/sleep 30))))

(defn handle-builders
  `callback for handling builders argument`
  [conn args]
  (def helptext
    `usage:
       list              List available builders
       history [builder] Get the history of builder
       history architecture [architecture]
                         Get the history for an architecture
       history maintainer [email]
                         Get the history for a maintainer
    `)
  (case (get args 0)
    "list" (list-builders conn)
    "needs" (each pkg (packages-need-build conn (get args 1))
              (print pkg))
    "history" (cond
                (= (get args 1) "architecture")
                  (if-let [architecture (get args 2)]
                    (list-build-history-by-architecture architecture conn)
                    (print helptext))
                (= (get args 1) "maintainer")
                  (if-let [email (get args 2)]
                    (list-build-history-by-maintainer email conn)
                    (print helptext))
                (get args 1)
                  (list-build-history (get args 1) conn)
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

(defn create-maintainer
  `Interactive prompt for creating a new maintainer`
  [conn]
  (print "new maintainer wizard")
  (def maintainer {:fname (user-prompt "First name:")
                   :lname (user-prompt "Last name:")
                   :email (user-prompt "Email:")})
  (pq/exec conn
           `insert into maintainer(email, fname, lname) values($1, $2, $3);`
           (get maintainer :email)
           (get maintainer :fname)
           (get maintainer :lname))
  maintainer)

(defn handle-maintainer
  `Callback for handling maintainer arguments`
  [conn args]
  (def helptext
    `usage:
       list                 List maintainers
       create               Create a maintainer
       delete [email]       Delete a maintainer`)
  (case (get args 0)
    "list" (list-maintainers conn)
    "create" (let [maintainer (create-maintainer conn)]
               (print (get maintainer :fname) " "
                      (get maintainer :lname) " "
                      (get maintainer :email)))
    "delete" (if-let [email (get args 1)]
               (delete-maintainer conn email)
               (print helptext))
    "help" (print helptext)
    (print helptext)))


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

  (def all-info @{:email "" :needs_build 0 :archs @[] :history @[]})
  (each pkg-info
      (values
       (pq/all conn
               `select m.email, pa.architecture, p.needs_build from package p
                natural join package_maintainer pm
                natural join maintainer m
                natural join packager_arch pa
                where p.package_name = $1;`
               package-name))
    (put all-info :email (get pkg-info :email))
    (put all-info :needs_build (get pkg-info :needs_build))
    (array/push (all-info :archs) (get pkg-info :architecture)))
  (each build (build-history-for-package conn package-name)
    (array/push (all-info :history) build))
  all-info)

(defn print-package-info
  `prints the results from package-info`
  [pkg-info]
  (print "Maintainer: " (pkg-info :email))
  (print "Architectures: " (string/join (pkg-info :archs) " "))
  (print "Needs build: "  (if (= (pkg-info :needs_build) 1) "yes" "no"))
  (print "Build history:")
  (each build (pkg-info :history)
    (print-build-history-row build)))

(defn build-package
  `Build a specific package, or build all of them if package is 'all'`
  [conn package]
  (case package
    "all" (pq/exec conn "update package set needs_build=1;")
    nil (error "expected some package name")
    (pq/exec conn "update package set needs_build=1 where package_name = $1;" package)))

(defn delete-package
  `Delete a package and all of its relationships`
  [conn package-name]
  (if (or (nil? package-name) (= package-name ""))
    (error "expected a package name")
    (do
      (pq/exec conn "begin transaction;")
      (pq/exec conn
               `delete from package_maintainer
                where package_id =
                  (select package_id from package where package_name = $1);`
               package-name)
      (pq/exec conn
               `delete from package_build
                where package_id =
                  (select package_id from package where package_name = $1);`
               package-name)
      (pq/exec conn
               `delete from packager_arch
                where package_id =
                  (select package_id from package where package_name = $1);`
               package-name)
      (pq/exec conn "delete from package where package_name = $1;" package-name)
      (pq/exec conn "commit;"))))

(defn handle-package
  `callback for handling package argument` 
  [conn args]
  (def helptext
    `usage:
       create         Create a new package
       list           List packages in the system
       info [package] Show info about a specific package
       build [package|all] Mark package(s) for building
       delete [package] Delete a package`)
  (case (get args 0)
    "list" (list-packages conn)
    "create" (let [pkg (create-package conn)]
	       (do
		 (print (get pkg :package-01-name))
		 (print (string/join (get pkg :package-02-arch) " "))))
    "info" (print-package-info (package-info conn (get args 1)))
    "build" (build-package conn (get args 1))
    "delete" (if-let [package-name (get args 1)]
               (delete-package conn package-name)
               (print helptext))
    (print helptext)))

(defn main
  [& args]
  (def conn (pq/connect credentials/database-url))
  (def repl (stream/lines (stream/make-stdin)))
  (ev/spawn-thread
    (try
      (do
        (def conn2 (pq/connect credentials/database-url))
        (builder-loop conn2))
      ([err fiber]
        (eprint "Builder thread error: " err))))
  (while (not= (fiber/status repl) :dead)
    (try
      (do
        (prin ">> ")
        (flush)
        (def commandstring (resume repl))
        (let [command (parse commandstring)]
          (case (get command :base)
            "help" (print helptext)
            "maintainer" (handle-maintainer conn (get command :args))
            "package" (handle-package conn (get command :args))
            "build" (handle-builders conn (get command :args))
            (print "Unknown command, try help"))))
      ([err fiber]
        (print "Command error: " err)
        (pq/exec conn "rollback;")))))
