<?php
/* Smarty version 3.1.29, created on 2018-12-23 12:18:00
  from "/home/mhd-01/www.enricod.it/htdocs/templates/gallery.tpl" */

if ($_smarty_tpl->smarty->ext->_validateCompiled->decodeProperties($_smarty_tpl, array (
  'has_nocache_code' => false,
  'version' => '3.1.29',
  'unifunc' => 'content_5c1f6ee84e2591_14140080',
  'file_dependency' => 
  array (
    '0b6c21da454304190bc61480fba7934c67888e4f' => 
    array (
      0 => '/home/mhd-01/www.enricod.it/htdocs/templates/gallery.tpl',
      1 => 1545560171,
      2 => 'file',
    ),
  ),
  'includes' => 
  array (
    'file:header.tpl' => 1,
    'file:footer.tpl' => 1,
  ),
),false)) {
function content_5c1f6ee84e2591_14140080 ($_smarty_tpl) {
$_smarty_tpl->smarty->ext->configLoad->_loadConfigFile($_smarty_tpl, "test.conf", "setup", 0);
?>

<?php $_smarty_tpl->smarty->ext->_subtemplate->render($_smarty_tpl, "file:header.tpl", $_smarty_tpl->cache_id, $_smarty_tpl->compile_id, 0, $_smarty_tpl->cache_lifetime, array('title'=>"Enrico Donelli Photography",'page'=>"galleries"), 0, false);
?>


<div id="blueimp-gallery" class="blueimp-gallery blueimp-gallery-controls">
    <div class="slides"></div>
    <h3 class="title"></h3>
    <a class="prev">‹</a>
    <a class="next">›</a>
    <a class="close">×</a>
    <a class="play-pause"></a>
    <ol class="indicator"></ol>
</div>

<div class="container">
    <!-- Full Page Image Background Carousel Header -->
    <header >
        <h1>Galleries / <?php echo $_smarty_tpl->tpl_vars['gallery']->value->nome;?>
</h1>
    </header>
    <div>
      <?php echo $_smarty_tpl->tpl_vars['gallery']->value->desc;?>

    </div>
    <div>
        <div id="links" >
           <?php
$_from = $_smarty_tpl->tpl_vars['images']->value;
if (!is_array($_from) && !is_object($_from)) {
settype($_from, 'array');
}
$__foreach_v_0_saved_item = isset($_smarty_tpl->tpl_vars['v']) ? $_smarty_tpl->tpl_vars['v'] : false;
$_smarty_tpl->tpl_vars['v'] = new Smarty_Variable();
$_smarty_tpl->tpl_vars['v']->_loop = false;
foreach ($_from as $_smarty_tpl->tpl_vars['v']->value) {
$_smarty_tpl->tpl_vars['v']->_loop = true;
$__foreach_v_0_saved_local_item = $_smarty_tpl->tpl_vars['v'];
?>
                <a href="photographs/galleries/<?php echo $_smarty_tpl->tpl_vars['gallery']->value->dirname;?>
/small/<?php echo $_smarty_tpl->tpl_vars['v']->value;?>
" title="<?php echo $_smarty_tpl->tpl_vars['v']->value;?>
" data-gallery>
                    <img style="padding:4px" src="photographs/galleries/<?php echo $_smarty_tpl->tpl_vars['gallery']->value->dirname;?>
/thumbs/<?php echo $_smarty_tpl->tpl_vars['v']->value;?>
" alt="<?php echo $_smarty_tpl->tpl_vars['v']->value;?>
">
                </a>
           <?php
$_smarty_tpl->tpl_vars['v'] = $__foreach_v_0_saved_local_item;
}
if ($__foreach_v_0_saved_item) {
$_smarty_tpl->tpl_vars['v'] = $__foreach_v_0_saved_item;
}
?>
        </div>

    </div>


</div>

<?php echo '<script'; ?>
>

document.getElementById('links').onclick = function (event) {
    event = event || window.event;
    var target = event.target || event.srcElement,
        link = target.src ? target.parentNode : target,
        options = {index: link, event: event},
        links = this.getElementsByTagName('a');
    blueimp.Gallery(links, options);
};

<?php echo '</script'; ?>
>

<?php $_smarty_tpl->smarty->ext->_subtemplate->render($_smarty_tpl, "file:footer.tpl", $_smarty_tpl->cache_id, $_smarty_tpl->compile_id, 0, $_smarty_tpl->cache_lifetime, array(), 0, false);
?>

<?php }
}
