(declare-project
  :name "distbuild-server"
  :description ```Server for orchestrating distributed package building ```
  :version "0.0.0")

(declare-source
  :prefix "distbuild-server"
  :source ["distbuild-server/init.janet"])