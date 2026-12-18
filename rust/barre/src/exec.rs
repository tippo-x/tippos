//! Le contexte d'exécution de zbus. L'API bloquante de zbus (`zbus::blocking`) crée son propre exécuteur tokio, avec un fil de travail par cœur, qui dort sans rien faire :
//! quatre fils et leurs piles pour rien. On utilise donc l'API asynchrone de zbus, menée à bout par `bloquer`, sur CET exécuteur : un seul fil de travail, sans minuterie.
use std::{future::Future, sync::OnceLock};
use tokio::runtime::{Builder, EnterGuard, Runtime};

fn exécuteur() -> &'static Runtime {
    static RT: OnceLock<Runtime> = OnceLock::new();
    RT.get_or_init(|| Builder::new_multi_thread().worker_threads(1).thread_name("zbus-tokio").enable_all().build().expect("exécuteur tokio"))
}
#[allow(dead_code)]
pub fn entrer() -> EnterGuard<'static> { exécuteur().enter() }
/// Attend la fin d'un appel zbus. À appeler depuis un fil ordinaire, jamais depuis une tâche de l'exécuteur ni à l'intérieur d'un autre `bloquer`.
pub fn bloquer<F: Future>(f: F) -> F::Output { exécuteur().block_on(f) }
/// Le prochain message d'un flux zbus.
#[allow(dead_code)]
pub async fn suivant<S: zbus::export::futures_core::Stream + Unpin>(s: &mut S) -> Option<S::Item> { std::future::poll_fn(|cx| std::pin::Pin::new(&mut *s).poll_next(cx)).await }
