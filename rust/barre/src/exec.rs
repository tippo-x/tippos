//! Le contexte d'exécution de zbus. Avec l'exécuteur tokio, certains appels (inscription d'un objet, signal) lancent une tâche : il leur faut un contexte tokio dans le fil appelant.
//! Un seul fil de travail, qui dort sans minuterie : aucun réveil au repos. Tout fil qui touche zbus entre dans ce contexte.
use std::sync::OnceLock;
use tokio::runtime::{Builder, EnterGuard, Runtime};

pub fn entrer() -> EnterGuard<'static> {
    static RT: OnceLock<Runtime> = OnceLock::new();
    RT.get_or_init(|| Builder::new_multi_thread().worker_threads(1).thread_name("zbus-tokio").enable_all().build().expect("exécuteur tokio")).enter()
}
